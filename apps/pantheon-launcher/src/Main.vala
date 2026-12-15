/*
 * Copyright (C) 2026 Milo / Pantheon Plus
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

namespace PantheonLauncher {

    private const string DBUS_NAME = "org.pantheon.Launcher";
    private const string DBUS_PATH = "/org/pantheon/Launcher";

    private const string LAUNCHER_CSS = """
/* Transparent fixed-size outer shell window — zero compositor frame, zero vertical jump */
window.launcher-window,
window.launcher-window.background,
window.launcher-window.csd,
window.launcher-window.solid-csd {
    background: transparent;
    background-color: transparent;
    background-image: none;
    border: none;
    box-shadow: none;
    outline: none;
}

window.launcher-window > decoration {
    background: transparent;
    border: none;
    box-shadow: none;
}

.launcher-canvas {
    background: transparent;
    background-color: transparent;
    background-image: none;
    border: none;
    box-shadow: none;
}

/* Elevated Pantheon 8 elementary card matching Pop!_OS Launcher geometry */
.launcher-card {
    background-color: #fafafa;
    color: #333333;
    border-radius: 10px;
    border: 1px solid rgba(0, 0, 0, 0.14);
    box-shadow:
        inset 0 1px 0 rgba(255, 255, 255, 0.85),
        0 10px 28px rgba(0, 0, 0, 0.16),
        0 2px 6px rgba(0, 0, 0, 0.08);
}

window.launcher-window.launcher-dark .launcher-card {
    background-color: #2d2d2d;
    color: #f2f2f2;
    border: 1px solid rgba(255, 255, 255, 0.10);
    box-shadow:
        inset 0 1px 0 rgba(255, 255, 255, 0.06),
        0 12px 32px rgba(0, 0, 0, 0.48),
        0 2px 6px rgba(0, 0, 0, 0.32);
}

/* Search area padding: symmetrical when empty, tighter bottom when results expand below */
.launcher-search-area {
    padding: 12px 14px 12px 14px;
}

.launcher-search-area.has-results {
    padding: 12px 14px 10px 14px;
}

/* Crisp recessed elementary search box with Pop!_OS-style Blueberry focus ring */
.launcher-input-bar {
    min-height: 44px;
    background-color: #ffffff;
    border: 1.5px solid rgba(0, 0, 0, 0.14);
    border-radius: 6px;
    padding: 0 12px;
    box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.04);
    transition: border-color 110ms ease, box-shadow 110ms ease;
}

window.launcher-window.launcher-dark .launcher-input-bar {
    background-color: #222222;
    border: 1.5px solid rgba(255, 255, 255, 0.10);
    box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.28);
}

.launcher-input-bar:focus-within,
.launcher-input-bar.focused {
    border-color: #3689e6;
    box-shadow:
        inset 0 1px 2px rgba(0, 0, 0, 0.03),
        0 0 0 1px rgba(54, 137, 230, 0.22);
}

window.launcher-window.launcher-dark .launcher-input-bar:focus-within,
window.launcher-window.launcher-dark .launcher-input-bar.focused {
    border-color: #64baff;
    box-shadow:
        inset 0 1px 2px rgba(0, 0, 0, 0.24),
        0 0 0 1px rgba(100, 186, 255, 0.22);
}

.launcher-search-icon {
    color: rgba(51, 51, 51, 0.48);
}

window.launcher-window.launcher-dark .launcher-search-icon {
    color: rgba(255, 255, 255, 0.48);
}

entry.launcher-entry {
    background: transparent;
    background-color: transparent;
    background-image: none;
    border: none;
    box-shadow: none;
    outline: none;
    padding: 0 2px;
    min-height: 36px;
    font-family: "IBM Plex Sans", sans-serif;
    font-size: 16px;
    font-weight: 400;
    color: #333333;
    caret-color: #333333;
}

entry.launcher-entry > text {
    color: #333333;
    caret-color: #333333;
}

entry.launcher-entry:focus-within {
    border: none;
    box-shadow: none;
    outline: none;
}

window.launcher-window.launcher-dark entry.launcher-entry,
window.launcher-window.launcher-dark entry.launcher-entry > text {
    color: #f2f2f2;
    caret-color: #f2f2f2;
}

entry.launcher-entry > text > placeholder,
entry.launcher-entry placeholder {
    color: rgba(51, 51, 51, 0.42);
}

window.launcher-window.launcher-dark entry.launcher-entry > text > placeholder,
window.launcher-window.launcher-dark entry.launcher-entry placeholder {
    color: rgba(255, 255, 255, 0.38);
}

/* Minimal borderless trailing buttons (only one shown at a time) */
button.launcher-bar-btn,
button.launcher-help-btn {
    min-width: 22px;
    min-height: 22px;
    padding: 0;
    border: none;
    background: transparent;
    background-color: transparent;
    box-shadow: none;
    border-radius: 4px;
    transition: background-color 100ms ease, color 100ms ease;
}

button.launcher-bar-btn {
    color: rgba(51, 51, 51, 0.44);
    -gtk-icon-size: 14px;
}

button.launcher-bar-btn:hover {
    background-color: rgba(0, 0, 0, 0.06);
    color: #333333;
}

window.launcher-window.launcher-dark button.launcher-bar-btn {
    color: rgba(255, 255, 255, 0.44);
}

window.launcher-window.launcher-dark button.launcher-bar-btn:hover {
    background-color: rgba(255, 255, 255, 0.09);
    color: #ffffff;
}

button.launcher-help-btn {
    font-family: "IBM Plex Sans", sans-serif;
    font-size: 13px;
    font-weight: 500;
    color: rgba(51, 51, 51, 0.34);
}

button.launcher-help-btn:hover {
    background-color: rgba(54, 137, 230, 0.10);
    color: #3689e6;
}

window.launcher-window.launcher-dark button.launcher-help-btn {
    color: rgba(255, 255, 255, 0.32);
}

window.launcher-window.launcher-dark button.launcher-help-btn:hover {
    background-color: rgba(100, 186, 255, 0.14);
    color: #64baff;
}

/* Hairline divider between search bar and result rows */
separator.launcher-top-sep {
    min-height: 1px;
    margin: 0;
    border: none;
    background-color: rgba(0, 0, 0, 0.08);
}

window.launcher-window.launcher-dark separator.launcher-top-sep {
    background-color: rgba(255, 255, 255, 0.08);
}

scrolledwindow.launcher-scroll {
    background-color: transparent;
}

.launcher-list {
    padding: 6px 8px 8px 8px;
    background-color: transparent;
}

separator.launcher-row-sep {
    min-height: 1px;
    margin: 0 12px;
    border: none;
    background-color: rgba(0, 0, 0, 0.06);
    transition: opacity 75ms ease;
}

window.launcher-window.launcher-dark separator.launcher-row-sep {
    background-color: rgba(255, 255, 255, 0.06);
}

separator.launcher-row-sep.hidden-sep {
    opacity: 0;
}

/* Crisp Pop!_OS result rows with Pantheon 8 Blueberry selection */
.launcher-row {
    min-height: 36px;
    padding: 5px 10px;
    border-radius: 6px;
    background-color: transparent;
    transition: background-color 75ms ease, box-shadow 75ms ease;
}

.launcher-row:hover:not(.selected):not(.launcher-notice-row) {
    background-color: rgba(0, 0, 0, 0.04);
}

window.launcher-window.launcher-dark .launcher-row:hover:not(.selected):not(.launcher-notice-row) {
    background-color: rgba(255, 255, 255, 0.05);
}

.launcher-row.selected {
    background-color: rgba(54, 137, 230, 0.15);
    box-shadow: inset 0 0 0 1px rgba(54, 137, 230, 0.24);
}

window.launcher-window.launcher-dark .launcher-row.selected {
    background-color: rgba(54, 137, 230, 0.27);
    box-shadow: inset 0 0 0 1px rgba(100, 186, 255, 0.24);
}

.launcher-cat-icon {
    color: rgba(51, 51, 51, 0.50);
}

window.launcher-window.launcher-dark .launcher-cat-icon {
    color: rgba(255, 255, 255, 0.50);
}

.launcher-row.selected .launcher-cat-icon {
    color: #3689e6;
}

window.launcher-window.launcher-dark .launcher-row.selected .launcher-cat-icon {
    color: #64baff;
}

.launcher-row-title {
    font-family: "IBM Plex Sans", sans-serif;
    font-size: 13.5px;
    font-weight: 500;
    color: #333333;
}

window.launcher-window.launcher-dark .launcher-row-title {
    color: #f2f2f2;
}

.launcher-row-desc {
    font-family: "IBM Plex Sans", sans-serif;
    font-size: 11.5px;
    font-weight: 400;
    color: rgba(51, 51, 51, 0.60);
}

window.launcher-window.launcher-dark .launcher-row-desc {
    color: rgba(255, 255, 255, 0.60);
}

/* Hover/selection-only context menu trigger (zero clutter on unselected rows) */
button.flat.image-button.launcher-ctx-btn {
    min-width: 24px;
    min-height: 24px;
    padding: 0;
    border-radius: 5px;
    border: none;
    background: transparent;
    -gtk-icon-size: 14px;
    opacity: 0;
    color: rgba(51, 51, 51, 0.58);
    transition: opacity 85ms ease, background-color 85ms ease;
}

window.launcher-window.launcher-dark button.flat.image-button.launcher-ctx-btn {
    color: rgba(255, 255, 255, 0.62);
}

.launcher-row:hover button.flat.image-button.launcher-ctx-btn,
.launcher-row.selected button.flat.image-button.launcher-ctx-btn {
    opacity: 0.72;
}

button.flat.image-button.launcher-ctx-btn:hover {
    opacity: 1.0;
    background-color: rgba(0, 0, 0, 0.08);
    color: #333333;
}

window.launcher-window.launcher-dark button.flat.image-button.launcher-ctx-btn:hover {
    opacity: 1.0;
    background-color: rgba(255, 255, 255, 0.12);
    color: #ffffff;
}

/* Pop!_OS-faithful lightweight right-aligned shortcut labels */
.launcher-shortcut-label {
    font-family: "IBM Plex Sans", sans-serif;
    font-size: 11.5px;
    font-weight: 400;
    font-feature-settings: "tnum";
    padding: 2px 6px;
    border-radius: 4px;
    color: rgba(51, 51, 51, 0.45);
    background-color: transparent;
}

window.launcher-window.launcher-dark .launcher-shortcut-label {
    color: rgba(255, 255, 255, 0.44);
}

.launcher-row.selected .launcher-shortcut-label {
    font-weight: 500;
    color: #0d52bf;
    background-color: rgba(54, 137, 230, 0.12);
}

window.launcher-window.launcher-dark .launcher-row.selected .launcher-shortcut-label {
    font-weight: 500;
    color: #8cd5ff;
    background-color: rgba(100, 186, 255, 0.15);
}

/* Context action popover */
popover.launcher-context-popover > contents {
    padding: 4px;
    border-radius: 8px;
}

.launcher-context-box {
    min-width: 170px;
}

button.launcher-context-item {
    padding: 6px 10px;
    border-radius: 5px;
    font-size: 12.5px;
    font-weight: 400;
}

button.launcher-context-item:hover {
    background-color: rgba(54, 137, 230, 0.16);
}
""";

    [DBus (name = "org.pantheon.Launcher")]
    public class LauncherDBusService : GLib.Object {
        private unowned LauncherApp app;

        public LauncherDBusService (LauncherApp app) {
            this.app = app;
        }

        public void toggle () throws DBusError, IOError {
            app.handle_toggle ();
        }

        public void show () throws DBusError, IOError {
            app.handle_show (null);
        }

        public void hide () throws DBusError, IOError {
            app.handle_hide ();
        }

        public bool is_visible () throws DBusError, IOError {
            return app.is_window_visible ();
        }

        public void reload_config () throws DBusError, IOError {
            app.handle_reload_config ();
        }
    }

    public class LauncherApp : Gtk.Application {
        private bool daemon_mode = false;
        private bool keep_open = false;
        private string? initial_query = null;
        private string? theme_override = null;

        private Config config;
        private LauncherService service;
        private PopShellFallbackBridge? fallback_bridge = null;
        private uint service_start_fallback_id = 0;
        private LauncherWindow? win = null;
        private bool css_loaded = false;
        private bool prefer_dark = false;
        private GenericArray<GLib.Settings> theme_watchers = new GenericArray<GLib.Settings> ();

        private uint bus_owner_id = 0;
        private uint dbus_reg_id = 0;
        private LauncherDBusService? dbus_service = null;

        public LauncherApp (
            bool daemon_mode,
            bool keep_open,
            string? initial_query,
            string? theme_override
        ) {
            Object (
                application_id: "io.elementary.pantheon.launcher",
                flags: ApplicationFlags.NON_UNIQUE
            );
            this.daemon_mode = daemon_mode;
            this.keep_open = keep_open;
            this.initial_query = initial_query;
            this.theme_override = theme_override;

            this.config = new Config ();
            this.service = new LauncherService (config.max_results);
        }

        protected override void startup () {
            base.startup ();

            load_theme_and_css ();

            if (daemon_mode) {
                hold ();
                register_dbus ();

                // Claim com.System76.PopShell (ALLOW_REPLACEMENT, no REPLACE) before spawning
                // pop-launcher so open windows work immediately via Gala DesktopIntegration
                // even before Gala reloads libpop-shell.so.
                fallback_bridge = new PopShellFallbackBridge ();
                fallback_bridge.settled.connect ((acquired) => {
                    if (service_start_fallback_id != 0) {
                        Source.remove (service_start_fallback_id);
                        service_start_fallback_id = 0;
                    }
                    service.start ();
                });
                fallback_bridge.start ();

                service_start_fallback_id = Timeout.add (250, () => {
                    service_start_fallback_id = 0;
                    service.start ();
                    return Source.REMOVE;
                });
            } else {
                service.start ();
            }
        }

        protected override void activate () {
            if (daemon_mode) {
                return;
            }
            handle_show (initial_query);
        }

        protected override void shutdown () {
            if (service_start_fallback_id != 0) {
                Source.remove (service_start_fallback_id);
                service_start_fallback_id = 0;
            }
            if (fallback_bridge != null) {
                fallback_bridge.stop ();
                fallback_bridge = null;
            }
            if (bus_owner_id != 0) {
                Bus.unown_name (bus_owner_id);
                bus_owner_id = 0;
            }
            service.shutdown ();
            base.shutdown ();
        }

        private void register_dbus () {
            bus_owner_id = Bus.own_name (
                BusType.SESSION,
                DBUS_NAME,
                BusNameOwnerFlags.NONE,
                on_bus_acquired,
                () => {},
                () => {
                    warning ("Could not acquire D-Bus name %s (another daemon may be running)", DBUS_NAME);
                    quit ();
                }
            );
        }

        private void on_bus_acquired (DBusConnection conn) {
            try {
                dbus_service = new LauncherDBusService (this);
                dbus_reg_id = conn.register_object (DBUS_PATH, dbus_service);
            } catch (IOError e) {
                warning ("Failed to register D-Bus object %s: %s", DBUS_PATH, e.message);
                quit ();
            }
        }

        private void ensure_window () {
            if (win == null) {
                win = new LauncherWindow (this, config, service, keep_open, prefer_dark);
                if (!daemon_mode && keep_open) {
                    win.close_request.connect (() => {
                        quit ();
                        return false;
                    });
                }
            }
        }

        public void handle_toggle () {
            config.reload ();
            if (!config.enabled && (win == null || !win.visible)) {
                return;
            }
            service.set_max_results (config.max_results);
            ensure_window ();

            if (win.visible) {
                if (win.within_toggle_debounce ()) {
                    win.present ();
                    return;
                }
                win.hide_launcher ();
            } else {
                apply_color_scheme ();
                win.open_launcher (null);
            }
        }

        public void handle_show (string? query) {
            config.reload ();
            if (!config.enabled && daemon_mode) {
                return;
            }
            service.set_max_results (config.max_results);
            ensure_window ();
            apply_color_scheme ();
            win.open_launcher (query);
        }

        public void handle_hide () {
            if (win != null && win.visible) {
                win.hide_launcher ();
            }
        }

        public bool is_window_visible () {
            return win != null && win.visible;
        }

        public void handle_reload_config () {
            config.reload ();
            service.set_max_results (config.max_results);
            if (!config.enabled && win != null && win.visible) {
                win.hide_launcher ();
            }
        }

        private bool detect_prefer_dark () {
            if (theme_override != null) {
                string t = theme_override.down ();
                if (t == "dark") {
                    return true;
                }
                if (t == "light") {
                    return false;
                }
            }

            string? gtk_theme_env = Environment.get_variable ("GTK_THEME");
            if (gtk_theme_env != null && gtk_theme_env.length > 0) {
                return gtk_theme_env.has_suffix (":dark");
            }

            var src = SettingsSchemaSource.get_default ();
            if (src != null) {
                var elem_schema = src.lookup ("io.elementary.settings-daemon.prefers-color-scheme", true);
                if (elem_schema != null && elem_schema.has_key ("color-scheme")) {
                    var s = new GLib.Settings ("io.elementary.settings-daemon.prefers-color-scheme");
                    string v = s.get_string ("color-scheme");
                    if (v == "dark" || v == "prefer-dark") {
                        return true;
                    }
                    if (v == "light" || v == "no-preference" || v == "default") {
                        // Also check GNOME interface schema before returning false
                    }
                }

                var gnome_schema = src.lookup ("org.gnome.desktop.interface", true);
                if (gnome_schema != null && gnome_schema.has_key ("color-scheme")) {
                    var s = new GLib.Settings ("org.gnome.desktop.interface");
                    if (s.get_string ("color-scheme") == "prefer-dark") {
                        return true;
                    }
                }
            }
            return false;
        }

        private void apply_color_scheme () {
            prefer_dark = detect_prefer_dark ();
            var settings = Gtk.Settings.get_default ();
            if (settings != null) {
                var prop = settings.get_class ().find_property ("gtk-interface-color-scheme");
                if (prop != null) {
                    var scheme = prefer_dark ? Gtk.InterfaceColorScheme.DARK : Gtk.InterfaceColorScheme.LIGHT;
                    settings.set ("gtk-interface-color-scheme", scheme);
                } else {
                    settings.set ("gtk-application-prefer-dark-theme", prefer_dark);
                }
            }
            if (win != null) {
                win.set_dark_theme (prefer_dark);
            }
        }

        private void setup_theme_watchers () {
            if (theme_watchers.length > 0 || theme_override != null) {
                return;
            }
            var src = SettingsSchemaSource.get_default ();
            if (src == null) {
                return;
            }
            string[] schemas = {
                "io.elementary.settings-daemon.prefers-color-scheme",
                "org.gnome.desktop.interface"
            };
            foreach (unowned string schema_id in schemas) {
                var schema = src.lookup (schema_id, true);
                if (schema != null && schema.has_key ("color-scheme")) {
                    var gs = new GLib.Settings (schema_id);
                    gs.changed["color-scheme"].connect (() => {
                        apply_color_scheme ();
                    });
                    theme_watchers.add (gs);
                }
            }
        }

        private void load_theme_and_css () {
            if (css_loaded) {
                apply_color_scheme ();
                return;
            }
            css_loaded = true;

            apply_color_scheme ();
            setup_theme_watchers ();

            var display = Gdk.Display.get_default ();
            if (display != null) {
                var provider = new Gtk.CssProvider ();
                provider.load_from_string (LAUNCHER_CSS);
                Gtk.StyleContext.add_provider_for_display (
                    display,
                    provider,
                    Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
                );
            }
        }
    }

    private static bool try_toggle_running_daemon () {
        try {
            var conn = Bus.get_sync (BusType.SESSION, null);
            conn.call_sync (
                DBUS_NAME,
                DBUS_PATH,
                DBUS_NAME,
                "Toggle",
                null,
                null,
                DBusCallFlags.NO_AUTO_START,
                1500,
                null
            );
            return true;
        } catch (Error e) {
            return false;
        }
    }

    public static int main (string[] args) {
        bool daemon_mode = false;
        bool keep_open = false;
        string? initial_query = null;
        string? theme_override = null;

        for (int i = 1; i < args.length; i++) {
            string arg = args[i];
            if (arg == "--daemon") {
                daemon_mode = true;
            } else if (arg == "--keep-open") {
                keep_open = true;
            } else if (arg.has_prefix ("--query=")) {
                initial_query = arg.substring ("--query=".length);
            } else if (arg == "--query" && i + 1 < args.length) {
                initial_query = args[++i];
            } else if (arg.has_prefix ("--theme=")) {
                theme_override = arg.substring ("--theme=".length);
            } else if (arg == "--theme" && i + 1 < args.length) {
                theme_override = args[++i];
            } else if (arg == "--help" || arg == "-h") {
                print ("Usage: pantheon-launcher [--daemon] [--keep-open] [--query=<text>] [--theme=dark|light]\n");
                return 0;
            }
        }

        // Default invocation without special QA/daemon flags: toggle running daemon fast
        if (!daemon_mode && !keep_open && initial_query == null && theme_override == null) {
            if (try_toggle_running_daemon ()) {
                return 0;
            }
        }

        var app = new LauncherApp (daemon_mode, keep_open, initial_query, theme_override);
        string[] empty_args = { args[0] };
        return app.run (empty_args);
    }
}
