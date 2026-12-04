# Changelog / Code Review

## Version 1.6.1

### Bug Fixes
- **Toggle Auto Start selalu tampak mati setelah restart**: Switch di-set `active = false` hardcoded dan tidak pernah dibaca ulang dari keadaan sebenarnya. Autostart yang masih terpasang (file `~/.config/autostart/com.github.gylangsatria.clipstory.desktop` ada, proses `--headless` jalan) tetap terlihat OFF setiap window dibuka. Sekarang status dibaca dari file autostart saat window dibuat (`is_autostart_enabled()`).
- **Toggle OFF tidak mencabut autostart**: Handler dulu hanya bereaksi saat switch dinyalakan. Sekarang mematikan switch memanggil `request_background()` tanpa flag `AUTOSTART`, dan backend portal (`xdg-desktop-portal-pantheon`) menghapus file autostart-nya.
- **Portal menolak request tidak lagi membuat switch "nyangkut"**: Bila portal menolak, switch dikembalikan ke keadaan sebelumnya; guard `autostart_syncing` mencegah handler `notify::active` terpanggil ulang saat itu.

### Technical
- `MainWindow.app_id` diambil dari `application_id`, dipakai untuk lokasi file autostart (`$XDG_CONFIG_HOME/autostart/<app-id>.desktop`).
- `request_autostart()` kini menerima `bool enable`; parent window hanya dibuat bila window sudah di-realize (`Xdp.parent_new_gtk()` mewajibkan widget sudah ter-realize).
- `commandline` portal **tetap** `app_id` + `--headless`: backend elementary memakai `commandline[0]` sebagai nama file autostart (fallback ke app id dari systemd scope), jadi memakai path `.desktop` penuh justru menghasilkan nama file yang tidak pernah dibaca dan toggle tidak bisa dimatikan.

### App indicator / system tray
- Diimplementasikan: `AppIndicator.Indicator` (StatusNotifierItem) dibuat saat startup — ikon muncul di wingpanel baik saat window disembunyikan (klik X) maupun saat jalan headless dari autostart. Klik-kiri ikon membuka window; menu tray menyediakan "Open ClipStory" dan "Quit".
- Ikon panel memakai ikon simbolik `edit-paste-symbolic` (vapi resmi memakai namespace `AppIndicator`). Ikon aplikasi penuh tampil kebesaran di wingpanel; ikon simbolik mengikuti ukuran tema.
- Build butuh `libayatana-appindicator3-dev` (vapi + pkg-config). Runtime `libayatana-appindicator3-1` sudah ada di host elementary dan `org.kde.StatusNotifierWatcher` (dimiliki `io.elementary.wingpanel`) aktif, jadi ikon langsung muncul di wingpanel.
- `Gtk.StatusIcon` ditolak: tidak jalan di sesi Wayland dan tidak punya akses root window di Flatpak.
- Indicator Wingpanel native tidak dipilih: komponen terpisah (`libwingpanel-dev` + Granite.Plugin) di luar paket aplikasi.
- Blocker Flatpak diselesaikan: `io.elementary.Platform` 9.1 tidak memuat `libayatana-appindicator3`, jadi library di-vendor sebagai modul Flatpak di `shared-modules/libayatana-appindicator/` (menarik intltool, libdbusmenu, ayatana-ido, libayatana-indicator). `libportal`, Granite, Gee, JSON-GLib sudah tersedia di runtime.

## Version 1.6.0

### Features
- **Autostart headless**: Saat "Auto Start" aktif, aplikasi berjalan di background tanpa memunculkan window setelah login. Opsi `--headless` ditambahkan (`HANDLES_COMMAND_LINE` + override `command_line()`), dan command portal di `request_autostart()` menyertakan `--headless`. Clipboard monitoring tetap jalan karena `hold()` menahan proses hidup. Launch manual dari menu tetap menampilkan window (single-instance re-show). ([#2](https://github.com/gylangsatria/clipstory/issues/2))
- **Persistensi preferensi via GSettings**: `max-items` dan `dark-mode` kini disimpan.

### Bug Fixes
- **Setting max history selalu balik ke default**: Sebelumnya `_max_items` selalu kembali ke 50 setiap launch. Sekarang dibaca dari GSettings (`max-items`, rentang 10–500). Nilai tersimpan benar-benar di-enforce saat startup.
- **Dark mode tidak tersimpan**: Pilihan user kini persist (`dark-mode`); bila belum pernah diubah, mengikuti preferensi sistem.

### Technical
- Schema baru `data/com.github.gylangsatria.clipstory.gschema.xml`, di-install dan di-compile lewat `subdir('data')` + `gnome.compile_schemas()`.

### Catatan upgrade
- Entry autostart yang sudah terdaftar sebelum update ini masih memakai command lama (tanpa `--headless`). Toggle Auto Start off→on sekali agar entry baru terpasang.

## Version 1.5.2

### Bug Fixes
- **Wayland polling overlap**: Guard `wayland_request_in_flight` memastikan hanya satu rantai request berjalan pada satu waktu; timer retry lama dibatalkan sebelum diganti.
- **Data loss saat quit**: Finalizer (`~ClipboardHistory()`) kini memanggil `save_history()` sehingga perubahan yang masih menunggu debounce 500ms tidak hilang.
- **max_items tidak di-enforce saat startup**: `load_history()` kini memanggil `trim_history()` bila jumlah item melebihi batas.
- **Trim macet saat semua item dipin**: Fallback menghapus item paling tua (beserta pin-nya) agar limit benar-benar dihormati.

## Version 1.5.0

### AppCenter Review Fixes
- **Rename aplikasi**: `Clipboard History` → `ClipStory` (nama unik sesuai rekomendasi reviewer)
- **Hapus referensi "for elementary OS"** dari deskripsi dan summary
- **Autostart via Portal**: Ganti penulisan file `.desktop` dengan `Xdp.Portal.request_background()` (xdg-desktop-portal)
- **Hapus `set_wmclass()` deprecated** — tidak diperlukan lagi, compiler warning hilang
- **Fix icon About dialog**: `set_logo_icon_name()` menggunakan Application ID lengkap
- **Fix `set_icon_name()` di window**: Dari `"clipboard-history"` → `"com.github.gylangsatria.clipboard-history"`
- **Flatpak manifest**: Runtime 8, finish-args minimal (wayland + x11-fallback)
- **Meson build**: Tambah dependency `libportal` dan `libportal-gtk3`

## Version 1.4.5

### AppCenter Readiness
- **Application ID baru**: `com.example.clipboardhistory` → `com.github.gylangsatria.clipboard-history` (standar AppCenter)
- **AppStream metainfo**: File `com.github.gylangsatria.clipboard-history.metainfo.xml` dengan screenshot, deskripsi, rilis, kategori
- **Flatpak manifest**: `com.github.gylangsatria.clipboard-history.yml` dengan runtime `io.elementary.Platform` 7
- **Ikon & desktop entry**: Semua file di-rename sesuai Application ID baru
- **Meson build**: Executable, install_data, dan metainfo semuanya menggunakan Application ID baru
- **README**: Badge AppCenter, instruksi Flatpak, struktur direktori diperbarui
- **Deb package**: Binary, control, dan file-file di dalamnya di-update

## Version 1.4.4

### Improvements
- **Screenshot untuk GitHub**: Menambahkan `assets/screenshot-dark.png` dan `assets/screenshot-light.png` yang di-link dari README agar muncul di GitHub social preview
- **README badges**: Menambahkan AppCenter badge untuk persiapan submission

## Version 1.4.3

### Bug Fixes
- **Wayland clipboard support**: Deteksi `XDG_SESSION_TYPE=wayland` untuk mengaktifkan polling mode yang ditingkatkan. Di Wayland, `owner_change` tidak tersedia, jadi clipboard di-poll dengan retry bertahap (0ms → 100ms → 300ms) untuk mengatasi race condition clipboard protocol.
- **Memory leak di refresh_list()**: Widget child sekarang di-`destroy()` setelah di-`remove()` dari ListBox. Signal `row_activated` dan `button_press_event` dipindahkan ke constructor sehingga hanya di-connect sekali, bukan setiap kali list di-refresh.
- **Residual timer cleanup**: Destructor sekarang juga membersihkan `wayland_delay_id` jika ada.

### Technical
- Restrukturasi `check_clipboard_async()` menjadi tiga method: `check_clipboard_wayland()` (dengan retry bertahap), `check_clipboard_text()` (X11 direct), dan `process_clipboard_text()` (shared logic).
- Handler events (`on_row_activated`, `on_list_button_press`) dipisah menjadi method dedicated untuk menghindari pembuatan lambda baru setiap refresh.

---

## Version 1.4.2

### Improvements
- **Double-click** on any history item to automatically copy it to clipboard (feedback "Copied!" appears on the Copy button)

---

## Version 1.4.1

### New Features
- Pin/unpin clipboard items — pinned items are protected from Clear All and auto-trim
- Pin button (📌) on each history item row
- Pinned state persists in JSON format (`{"text": "...", "pinned": true/false}`)
- Auto-migration from legacy JSON format (array of strings)
- **Double-click** on any history item to automatically copy it to clipboard

### Bug Fixes
- `clear_all()` now only removes non-pinned items
- `max_items` trim skips pinned items
- Remove pin automatically when item is deleted

## Version 1.4.0

### New Features
- Clipboard monitoring now keeps running even when window is closed (hide-on-delete)
- Re-open window by running `clipboard-history` again while app is running in background
- Debounced JSON persistence (500ms debounce — reduces disk writes)
- **Ctrl+Q** shortcut to quit application completely
- Dev script: add separate menu options for Build (meson setup), Compile (meson compile), and Install (sudo ninja install)
- Ignore generated files in `deb-package/usr/bin/`, `usr/share/`, `etc/` via `.gitignore`

### Bug Fixes
- Fix clipboard not detected from some apps (Electron, Chromium, Wayland) by adding polling fallback (400ms)
- Fix app exiting completely when window is closed (monitoring stops)
- Fix `save_history()` writing to disk on every clipboard change (now debounced with 500ms debounce timer)
- Fix redundant `#if !GTK_3_22` dead code (both branches were identical)
- Fix duplicate `show_all()` call in constructor
- Fix license mismatch (README said MIT, About dialog used GPL-3.0)
- Fix missing `libjson-glib-1.0-0` dependency in deb package control file
- Fix `Gdk.Screen.get_default()` could return `null` on Wayland (add null check in `apply_dark_mode`)
- Fix `.gitignore` trailing slash on `deb-package.deb` pattern (file, not directory)
- Fix `dev-setup.sh` uninstall missing `libjson-glib-dev`
- Fix `info_label` showing invalid range when offset exceeds total items
- Fix unreachable `try-catch` clauses on `set_icon_name()` and `set_logo_icon_name()`
- Fix tracked compiled binary `deb-package/usr/bin/clipboard-history` (removed from git tracking)
- Update README project structure to match actual files

---

## Version 1.3.0

### New Features
- Configurable max history items via settings popover
- JSON file persistence for clipboard history
- Dark mode toggle
- Auto Start toggle in settings (enable/disable startup via GUI)

### Bug Fixes & Improvements
- Fix text stripping inconsistency in `check_clipboard_async()` (use `cleaned_text` instead of `text` for history storage)
- Prevent unnecessary `owner_change` signal in `copy_again()`
- Add GTK and X-GNOME-Utilities to desktop file categories
- Improve search placeholder text
- Simplify `get_preview()` function
- Correct uninstall command in README

---

## Version 1.2.0 — Bug Report & Improvement Suggestions

### Fixes Applied

| #   | Issue                                       | Status                  | Commit                                                            |
| --- | ------------------------------------------- | ----------------------- | ----------------------------------------------------------------- |
| 1   | indicator.vala not compiled                 | Resolved (file deleted) | `chore: remove unused indicator.vala (dead code)`                 |
| 2   | ClipboardIndicator class never instantiated | Resolved (file deleted) | `chore: remove unused indicator.vala (dead code)`                 |
| 3   | refresh_list() not called on startup        | Fixed                   | `fix: call refresh_list() on startup to populate initial UI`      |
| 4   | Timeout timer never stopped                 | Fixed                   | `fix: prevent dangling timer reference in ClipboardHistory`       |
| 5   | Typo in asset filename                      | Fixed                   | `fix: correct typo in asset filename (cliboard -> clipboard)`     |
| 6   | Gtk.StatusIcon is deprecated                | Resolved (file deleted) | `chore: remove unused indicator.vala (dead code)`                 |
| 7   | Version mismatch                            | Fixed                   | `fix: sync deb package version with app version (1.2 -> 1.2.0)`   |
| 8   | No autostart configuration                  | Fixed                   | `feat: add autostart configuration for clipboard manager`         |
| 9   | Redundant clipboard polling mechanism       | Fixed                   | `fix: remove redundant clipboard polling timer`                   |
| 10  | max_items is hardcoded                      | Fixed                   | `feat: make max_items configurable via settings popover`          |
| 11  | copy_again() triggers unnecessary owner_change signal | Fixed | `fix: prevent unnecessary owner_change signal in copy_again()` |
| 12  | Incorrect uninstall instruction in README    | Fixed                   | `fix: correct uninstall command in README (meson install -> ninja uninstall)` |
| 13  | Improve .gitignore                          | Done                    | `chore: improve .gitignore with build artifacts and editor files` |
| 14  | Improve Desktop file categories             | Fixed                   | `feat: add GTK and X-GNOME-Utilities to desktop file categories` |
| 15  | Improve SearchEntry placeholder text        | Fixed                   | `fix: update placeholder text to "Search clipboard history..."` |
| 16  | Simplify get_preview function               | Fixed                   | `refactor: remove redundant lines.length == 0 check in get_preview` |
| 19  | Persist clipboard history                   | Fixed                   | `feat: add JSON file persistence for clipboard history` |
| 20  | Add max_items configuration UI              | Fixed                   | `feat: make max_items configurable via settings popover` |

### Remaining Issues

#### Suggestions for Improvement

17. **Add keyboard shortcuts**
    - No keyboard shortcuts exist (e.g., `Ctrl+F` to focus search, `Delete` to remove selected item, `Escape` to close window).

18. **Wingpanel indicator integration**
    - Add a Wingpanel indicator icon in the top panel so users can access clipboard history without opening the full window.
    - The indicator popover would show recent history items and quick actions (copy, pin, clear).
    - Requires a separate Wingpanel plugin (shared library).

### Priority Summary (Remaining)

| Priority | Items                                                                       |
| -------- | --------------------------------------------------------------------------- |
| High     | —                                                                           |
| Medium   | #18 (Wingpanel indicator)                                                   |
| Low      | #17 (keyboard shortcuts)  |
