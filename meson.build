project('clipstory', 'vala', version: '1.6.1')

gnome = import('gnome')

# vapi lokal untuk libayatana-appindicator (bindings bawaan menarik Dbusmenu-0.4)
add_project_arguments('--vapidir=' + meson.current_source_dir() / 'vapi', language: 'vala')

gtk = dependency('gtk+-3.0')
granite = dependency('granite')
gee = dependency('gee-0.8')
json_glib = dependency('json-glib-1.0')
libportal = dependency('libportal')
libportal_gtk3 = dependency('libportal-gtk3')
appindicator = dependency('ayatana-appindicator3-0.1')

app_id = 'com.github.gylangsatria.clipstory'

executable(
    app_id,
    [
        'src/main.vala',
        'src/window.vala',
        'src/clipboard-history.vala'
    ],
    dependencies: [gtk, granite, gee, json_glib, libportal, libportal_gtk3, appindicator],
    install: true
)

install_data(
    'data/com.github.gylangsatria.clipstory.desktop',
    install_dir: join_paths(get_option('datadir'), 'applications')
)

install_data(
    'data/icons/hicolor/128x128/apps/com.github.gylangsatria.clipstory.png',
    install_dir: join_paths(get_option('datadir'), 'icons/hicolor/128x128/apps')
)

# AppStream metainfo
install_data(
    'data/com.github.gylangsatria.clipstory.metainfo.xml',
    install_dir: join_paths(get_option('datadir'), 'metainfo')
)

# GSettings schema
subdir('data')

# Compile the GSettings schema after install so the app finds it at runtime
gnome.post_install(glib_compile_schemas: true)