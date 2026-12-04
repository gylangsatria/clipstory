using Gtk;
using Gee;

public class ClipboardHistory : Object {

    public ArrayList<string> history = new ArrayList<string>();
    private HashSet<string> pinned = new HashSet<string>();
    private Clipboard clipboard;
    private Gdk.Display display;
    private string last_text = "";
    private int _max_items = 50;
    private string data_file;
    private GLib.Settings settings;

    public int max_items {
        get { return _max_items; }
        set {
            _max_items = value;
            settings.set_int("max-items", value);
            trim_history();
            history_changed();
        }
    }

    public signal void history_changed();

    private uint poll_timer_id = 0;
    private uint save_debounce_id = 0;
    private uint wayland_delay_id = 0;
    private bool wayland_detected = false;
    private bool wayland_request_in_flight = false;

    public ClipboardHistory () {

        clipboard = Clipboard.get(Gdk.SELECTION_CLIPBOARD);
        display = Gdk.Display.get_default();

        // Baca max_items tersimpan; tanpa ini selalu balik ke default 50
        settings = new GLib.Settings("com.github.gylangsatria.clipstory");
        _max_items = settings.get_int("max-items");

        // Deteksi Wayland — di Wayland owner_change tidak reliabel
        string? session_type = Environment.get_variable("XDG_SESSION_TYPE");
        wayland_detected = (session_type != null && session_type.down() == "wayland");

        if (wayland_detected) {
            // Wayland: polling prioritas lebih tinggi + delay async untuk hindari race
            message("Wayland detected: using enhanced polling mode");
        } else {
            // X11: owner_change cukup reliable, polling sebagai fallback
            clipboard.owner_change.connect(() => {
                check_clipboard_async();
            });
        }

        // Setup data file path
        string data_dir = Path.build_filename(
            Environment.get_user_data_dir(), "clipboard-history"
        );
        data_file = Path.build_filename(data_dir, "history.json");

        // Buat direktori jika belum ada
        DirUtils.create_with_parents(data_dir, 0755);

        // Muat history dari file
        load_history();

        // Simpan history — pakai debounce supaya tidak nulis file tiap 400ms
        this.history_changed.connect(() => {
            if (save_debounce_id > 0) {
                GLib.Source.remove(save_debounce_id);
            }
            save_debounce_id = GLib.Timeout.add(500, () => {
                save_history();
                save_debounce_id = 0;
                return false;
            });
        });

        // Polling tiap 400ms: mekanisme utama di Wayland, fallback di X11
        poll_timer_id = GLib.Timeout.add(400, () => {
            check_clipboard_async();
            return GLib.Source.CONTINUE;
        });
    }

    ~ClipboardHistory() {
        if (poll_timer_id > 0) {
            GLib.Source.remove(poll_timer_id);
            poll_timer_id = 0;
        }
        if (save_debounce_id > 0) {
            GLib.Source.remove(save_debounce_id);
            save_debounce_id = 0;
        }
        if (wayland_delay_id > 0) {
            GLib.Source.remove(wayland_delay_id);
            wayland_delay_id = 0;
        }

        // Simpan state pending saat quit; save_history() baca state live jadi aman
        save_history();
    }

    void check_clipboard_async() {
        // Wayland: request_text sering null di awal → retry bertahap
        if (wayland_detected) {
            check_clipboard_wayland(0);
        } else {
            check_clipboard_text();
        }
    }

    // Retry bertahap (0/100/300ms); guard agar hanya satu rantai request jalan
    private void check_clipboard_wayland(int attempt) {
        if (attempt > 2) {
            wayland_request_in_flight = false;
            return; // Max 3 attempts
        }

        if (wayland_request_in_flight) {
            return; // rantai retry lain masih berjalan, hindari overlap
        }
        wayland_request_in_flight = true;

        clipboard.request_text((cb, text) => {
            if (text == null) {
                // Retry dengan delay bertahap; lepas guard di dalam timer abaik
                if (attempt < 2) {
                    int delay = (attempt == 0) ? 100 : 200;
                    if (wayland_delay_id > 0) {
                        GLib.Source.remove(wayland_delay_id);
                    }
                    wayland_delay_id = GLib.Timeout.add(delay, () => {
                        wayland_delay_id = 0;
                        wayland_request_in_flight = false;
                        check_clipboard_wayland(attempt + 1);
                        return false;
                    });
                } else {
                    // Percobaan terakhir gagal — lepas guard biar poll berikutnya bisa coba lagi
                    wayland_request_in_flight = false;
                }
                return;
            }
            wayland_request_in_flight = false;
            process_clipboard_text(text);
        });
    }

    // X11: request langsung (X11 punya clipboard synchronously)
    private void check_clipboard_text() {
        clipboard.request_text((cb, text) => {
            if (text == null) return;
            process_clipboard_text(text);
        });
    }

    private void process_clipboard_text(string text) {
        var cleaned_text = text.strip();

        if (cleaned_text == "" || cleaned_text == last_text)
            return;

        last_text = cleaned_text;

        // hindari duplikat
        history.remove(cleaned_text);
        history.insert(0, cleaned_text);

        trim_history();

        history_changed();
    }

    // Buang item non-pinned tertua; jika semua di-pin, tetap paksa hormati batas
    private void trim_history() {
        while (history.size > _max_items) {
            bool removed = false;
            // Prioritas 1: cari dari belakang — item non-pinned paling tua
            for (int i = history.size - 1; i >= 0; i--) {
                if (!pinned.contains(history.@get(i))) {
                    history.remove_at(i);
                    removed = true;
                    break;
                }
            }
            if (removed) continue;

            // Prioritas 2: semua item di-pin — hapus paling tua sekaligus pin-nya
            string victim = history.@get(history.size - 1);
            pinned.remove(victim);
            history.remove_at(history.size - 1);
        }
    }

    public void copy_again(string text) {
        // Set last_text dulu agar signal owner_change tidak memproses ulang
        last_text = text;
        clipboard.set_text(text, -1);
        clipboard.store(); 
    }

    // Pin / unpin item
    public bool is_pinned(string text) {
        return pinned.contains(text);
    }

    public void toggle_pin(string text) {
        if (pinned.contains(text)) {
            pinned.remove(text);
        } else {
            pinned.add(text);
        }
        history_changed();
    }

    public ArrayList<string> search(string query) {

        var results = new ArrayList<string>();
        var q = query.down();

        foreach (var item in history) {
            if (item.down().contains(q)) {
                results.add(item);
            }
        }

        return results;
    }

    // hapus item tertentu
    public void remove_item(string text) {
        pinned.remove(text); // Lepas pin juga
        history.remove(text);
        history_changed();
    }

    // hapus semua history (kecuali yang di-pin)
    public void clear_all() {
        var to_remove = new ArrayList<string>();
        foreach (var item in history) {
            if (!pinned.contains(item)) {
                to_remove.add(item);
            }
        }
        foreach (var item in to_remove) {
            history.remove(item);
        }
        history_changed();
    }

    // Simpan history ke file JSON
    private void save_history() {
        try {
            var builder = new Json.Builder();
            builder.begin_array();
            foreach (var item in history) {
                builder.begin_object();
                    builder.set_member_name("text");
                    builder.add_string_value(item);
                    builder.set_member_name("pinned");
                    builder.add_boolean_value(pinned.contains(item));
                builder.end_object();
            }
            builder.end_array();

            var generator = new Json.Generator();
            generator.set_root(builder.get_root());
            generator.to_file(data_file);
        } catch (Error e) {
            warning("Failed to save clipboard history: %s", e.message);
        }
    }

    // Muat history dari file JSON
    private void load_history() {
        try {
            var parser = new Json.Parser();
            parser.load_from_file(data_file);

            var root = parser.get_root();
            if (root == null || root.get_node_type() != Json.NodeType.ARRAY)
                return;

            var arr = root.get_array();
            for (int i = 0; i < arr.get_length(); i++) {
                var node = arr.get_element(i);
                if (node.get_node_type() == Json.NodeType.OBJECT) {
                    // Format baru: {"text": "...", "pinned": true/false}
                    var obj = node.get_object();
                    var text = obj.get_string_member("text");
                    if (text != null) {
                        history.add(text);
                        if (obj.get_boolean_member("pinned")) {
                            pinned.add(text);
                        }
                    }
                } else {
                    // Format lama (array of strings) — migrasi otomatis
                    var item = arr.get_string_element(i);
                    if (item != null) {
                        history.add(item);
                    }
                }
            }

            // Enforce max_items setelah load — pakai nilai tersimpan dari GSettings.
            if (history.size > _max_items) {
                trim_history();
            }
        } catch (Error e) {
            // File belum ada — bukan error
            if (!(e is FileError.NOENT)) {
                warning("Failed to load clipboard history: %s", e.message);
            }
        }
    }
}