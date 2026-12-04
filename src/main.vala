using Gtk;
using AppIndicator;

public class ClipboardApp : Gtk.Application {

    const string APP_ID = "com.github.gylangsatria.clipstory";

    ClipboardHistory manager;
    MainWindow? window = null;
    Indicator? indicator = null;

    // Mode headless: jalan di background tanpa menampilkan window (untuk autostart)
    bool headless = false;

    public ClipboardApp() {
        Object(application_id: APP_ID,
               flags: ApplicationFlags.HANDLES_COMMAND_LINE);
    }

    protected override void startup() {
        base.startup();

        // Action quit dengan shortcut Ctrl+Q
        var quit_action = new SimpleAction("quit", null);
        quit_action.activate.connect(() => {
            this.quit();
        });
        this.add_action(quit_action);
        this.set_accels_for_action("app.quit", {"<Control>q"});

        // Flag harus bersih tiap startup; command_line() bisa dipanggil sebelum activate()
        headless = false;

        // Tahan proses hidup agar monitoring jalan terus di background
        this.hold();
    }

    protected override void activate() {

        if (window == null) {
            manager = new ClipboardHistory();
            window = new MainWindow(this, manager);

            // Klik X sembunyikan window, bukan destroy, agar monitoring tetap jalan
            window.delete_event.connect(() => {
                window.hide_on_delete();
                return true;
            });
        }

        build_indicator();

        // Headless (autostart) tidak menampilkan window; launch manual tetap menampilkan
        if (!headless) {
            window.show_all();
            window.present();
        }
        headless = false;
    }

    // Tray panel untuk buka/quit saat window disembunyikan atau jalan headless
    private void build_indicator() {
        if (indicator != null) {
            return;
        }

        // Ikon simbolik agar ukuran di panel ikut tema
        indicator = new Indicator(APP_ID, "edit-paste-symbolic", IndicatorCategory.APPLICATION_STATUS);
        indicator.set_title("ClipStory");
        indicator.set_status(IndicatorStatus.ACTIVE);

        var menu = new Gtk.Menu();

        var open_item = new Gtk.MenuItem.with_label("Open ClipStory");
        open_item.activate.connect(show_window);
        menu.append(open_item);

        menu.append(new Gtk.SeparatorMenuItem());

        var quit_item = new Gtk.MenuItem.with_label("Quit");
        quit_item.activate.connect(() => this.quit());
        menu.append(quit_item);

        menu.show_all();
        indicator.set_menu(menu);

        // Klik-kiri ikon panel membuka window
        indicator.set_secondary_activate_target(open_item);
    }

    private void show_window() {
        var w = window;
        if (w == null) {
            activate();
            return;
        }
        w.show_all();
        w.present();
    }

    public override int command_line(ApplicationCommandLine command_line) {
        OptionEntry[] options = {
            // Long-only: short 'h' menimpa -h/--help bawaan GLib
            {"headless", 0, 0, OptionArg.NONE, ref headless,
             "Mulai tanpa menampilkan window", null},
        };

        // OptionContext.parse menghapus string dari array, jadi pakai salinan
        string[] args = command_line.get_arguments();
        string[] _args = new string[args.length];
        for (int i = 0; i < args.length; i++) {
            _args[i] = args[i];
        }

        try {
            var ctx = new OptionContext();
            ctx.set_help_enabled(true);
            ctx.add_main_entries(options, null);
            unowned string[] tmp = _args;
            ctx.parse(ref tmp);
        } catch (OptionError e) {
            command_line.printerr("error: %s\n", e.message);
            return 1;
        }

        activate();
        return 0;
    }

    public static int main(string[] args) {
        return new ClipboardApp().run(args);
    }
}