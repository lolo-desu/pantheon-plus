project('gala-kimpanel', 'c', 'vala',
    version: '1.0.0',
    license: 'GPL-3.0-or-later',
    meson_version: '>= 0.60.0',
)

fs = import('fs')
cc = meson.get_compiler('c')

gala_dep = dependency('gala', version: '>= 8.0.0')

# Auto-detect installed Mutter API (Arch/CachyOS Mutter 51+ or Debian/Ubuntu Mutter 12-18)
mutter_api_opt = get_option('mutter_api')
mutter_candidates = mutter_api_opt != '' ? [mutter_api_opt] : ['51', '18', '17', '16', '15', '14', '13', '12']

mutter_api = ''
libmutter_dep = dependency('', required: false)
foreach api : mutter_candidates
    cand = dependency('libmutter-' + api, required: false)
    if cand.found()
        mutter_api = api
        libmutter_dep = cand
        break
    endif
endforeach

if not libmutter_dep.found()
    error('Could not find any supported libmutter development package (tried: ' + ', '.join(mutter_candidates) + '). Pass -Dmutter_api=<N> to override.')
endif

mutter_dep = [
    libmutter_dep,
    dependency('mutter-cogl-' + mutter_api),
    dependency('mutter-clutter-' + mutter_api),
]
mutter_mtk_dep = dependency('mutter-mtk-' + mutter_api, required: false)
if mutter_mtk_dep.found()
    mutter_dep += mutter_mtk_dep
endif

mutter_typelib_dir = libmutter_dep.get_variable(
    pkgconfig: 'typelibdir',
    default_value: libmutter_dep.get_variable(
        pkgconfig: 'pkglibdir',
        default_value: libmutter_dep.get_variable(pkgconfig: 'libdir', default_value: ''),
    ),
)

glib_dep = dependency('glib-2.0')
gobject_dep = dependency('gobject-2.0')
gio_dep = dependency('gio-2.0')
gio_unix_dep = dependency('gio-unix-2.0')
gee_dep = dependency('gee-0.8')
cairo_dep = dependency('cairo')
pango_dep = dependency('pango')
pangocairo_dep = dependency('pangocairo')
m_dep = cc.find_library('m', required: false)

c_flags = [
    '-DCLUTTER_ENABLE_COMPOSITOR_API',
    '-DCLUTTER_ENABLE_EXPERIMENTAL_API',
    '-DCOGL_ENABLE_EXPERIMENTAL_API',
    '-DCOGL_ENABLE_EXPERIMENTAL_2_0_API',
]

# Prefer system-installed Mutter VAPIs (e.g. Debian/Ubuntu libmutter-*-dev / /usr/share/vala/vapi);
# fall back to bundled vapi/ when matching bundled API (e.g. mutter_api == '51').
vapi_dir = meson.current_source_dir() / 'vapi'
mutter_vapi_name = 'libmutter-' + mutter_api + '.vapi'
has_system_vapi = (
    fs.exists('/usr/share/vala/vapi' / mutter_vapi_name)
    or fs.exists('/usr/local/share/vala/vapi' / mutter_vapi_name)
)

vala_flags = ['--define=HAS_MUTTER' + mutter_api]
if not has_system_vapi and fs.exists(vapi_dir / mutter_vapi_name)
    vala_flags += ['--vapidir=' + vapi_dir]
    message('Using bundled Mutter ' + mutter_api + ' VAPIs from ' + vapi_dir)
else
    message('Using system Mutter ' + mutter_api + ' VAPIs')
endif

plugin_sources = files(
    'src/Theme.vala',
    'src/Renderer.vala',
    'src/DBusService.vala',
    'src/TrayBridge.vala',
    'src/PopupActor.vala',
    'src/Main.vala',
)

# Compute install_rpath dynamically from gala libdir + mutter private libdir
rpath_dirs = []
local_gala_dir = join_paths(get_option('prefix'), get_option('libdir'), 'gala')
rpath_dirs += local_gala_dir

gala_pc_libdir = gala_dep.get_variable(pkgconfig: 'libdir', default_value: '')
if gala_pc_libdir != '' and not rpath_dirs.contains(gala_pc_libdir)
    rpath_dirs += gala_pc_libdir
endif
if mutter_typelib_dir != '' and not rpath_dirs.contains(mutter_typelib_dir)
    rpath_dirs += mutter_typelib_dir
endif

shared_module('kimpanel',
    plugin_sources,
    dependencies: [
        gala_dep,
        mutter_dep,
        glib_dep,
        gobject_dep,
        gio_dep,
        gio_unix_dep,
        gee_dep,
        cairo_dep,
        pango_dep,
        pangocairo_dep,
        m_dep,
    ],
    vala_args: vala_flags,
    c_args: c_flags,
    install_rpath: ':'.join(rpath_dirs),
    install: true,
    install_dir: join_paths(get_option('libdir'), 'gala', 'plugins'),
)

# Standalone preview renderer (not installed) sharing Theme.vala + Renderer.vala verbatim
executable('gala-kimpanel-preview',
    files(
        'src/Theme.vala',
        'src/Renderer.vala',
        'src/PreviewMain.vala',
    ),
    dependencies: [
        glib_dep,
        gobject_dep,
        cairo_dep,
        pango_dep,
        pangocairo_dep,
        m_dep,
    ],
    install: false,
)
