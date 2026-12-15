project(
    'wingpanel-indicator-tray',
    'vala', 'c',
    version: '1.0.0',
    license: 'MIT',
    meson_version: '>= 0.58.0'
)

fs = import('fs')

wingpanel_pc_name = 'wingpanel-9'
wingpanel_dep = dependency('wingpanel-9', required: false)
if not wingpanel_dep.found()
    wingpanel_pc_name = 'wingpanel'
    wingpanel_dep = dependency('wingpanel', required: true)
endif

wingpanel_indicatorsdir = wingpanel_dep.get_variable(
    pkgconfig: 'indicatorsdir',
    default_value: join_paths(get_option('libdir'), 'wingpanel'),
)

tray_vala_args = ['--pkg=posix']

# Auto-detect Wingpanel 9.x top-level Wingpanel.ServerType vs 8.0.x Wingpanel.IndicatorManager.ServerType
wingpanel_top_level_server_type = false
if wingpanel_dep.version().version_compare('>= 9.0.0')
    wingpanel_top_level_server_type = true
else
    foreach vapi_dir : ['/usr/share/vala/vapi', '/usr/local/share/vala/vapi']
        vapi_path = join_paths(vapi_dir, wingpanel_pc_name + '.vapi')
        if fs.is_file(vapi_path)
            vapi_probe = run_command(
                'awk',
                '/^\tpublic enum ServerType/{found=1} END{exit !found}',
                vapi_path,
                check: false,
            )
            if vapi_probe.returncode() == 0
                wingpanel_top_level_server_type = true
            endif
            break
        endif
    endforeach
endif

if wingpanel_top_level_server_type
    tray_vala_args += ['-D', 'WINGPANEL_9_SERVER_TYPE']
endif

shared_module(
    'tray',
    'src/Indicator.vala',
    'src/Watcher.vala',
    'src/ItemIndicator.vala',
    'src/DBusMenuView.vala',
    dependencies: [
        dependency('glib-2.0'),
        dependency('gobject-2.0'),
        dependency('gio-2.0'),
        dependency('gio-unix-2.0'),
        dependency('gmodule-2.0'),
        dependency('gee-0.8'),
        dependency('gtk4'),
        dependency('granite-7'),
        dependency('gdk-pixbuf-2.0'),
        wingpanel_dep,
    ],
    vala_args: tray_vala_args,
    c_args: [
        '-Wno-unused-variable',
        '-Wno-unused-but-set-variable',
        '-Wno-discarded-qualifiers',
        '-Wno-incompatible-pointer-types',
        '-Wno-address',
    ],
    install: true,
    install_dir: wingpanel_indicatorsdir,
)
