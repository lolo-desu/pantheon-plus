/*
 * Pantheon Plus Semi-Skeuomorphic Control Center — System Backend
 * Toolkit-agnostic (shared between GTK3 wingpanel 8.0.x and GTK4 wingpanel-9).
 * SPDX-License-Identifier: MIT
 */

namespace PantheonControlCenter {

    public struct MediaState {
        public bool active;
        public bool playing;
        public string bus_name;
        public string title;
        public string artist;
    }

    public class SystemBackend : Object {
        public bool control_center_enabled { get; private set; default = false; }
        public bool wifi_enabled { get; private set; default = false; }
        public string wifi_ssid { get; private set; default = "未连接"; }
        public bool bt_enabled { get; private set; default = false; }
        public bool dnd_enabled { get; private set; default = false; }
        public bool dark_mode { get; private set; default = false; }
        public bool night_light { get; private set; default = false; }
        public bool caffeine_active { get; private set; default = false; }

        public bool has_brightness { get; private set; default = false; }
        public double brightness { get; private set; default = 0.8; }

        public double volume { get; private set; default = 0.5; }
        public bool muted { get; private set; default = false; }

        public MediaState media;

        public signal void config_changed ();
        public signal void state_updated ();

        private FileMonitor? config_monitor = null;
        private string config_path = "";
        private GLib.Settings? iface_settings = null;
        private GLib.Settings? color_settings = null;
        private GLib.Settings? notif_settings = null;
        private string backlight_dir = "";
        private int backlight_max = 0;

        public SystemBackend () {
            media = MediaState () {
                active = false,
                playing = false,
                bus_name = "",
                title = "暂无播放",
                artist = "媒体控制"
            };

            init_settings ();
            detect_backlight ();
            setup_config_watch ();
            reload_config ();
        }

        private void init_settings () {
            unowned var src = SettingsSchemaSource.get_default ();
            if (src == null) {
                return;
            }
            var s_iface = src.lookup ("org.gnome.desktop.interface", true);
            if (s_iface != null && s_iface.has_key ("color-scheme")) {
                iface_settings = new GLib.Settings ("org.gnome.desktop.interface");
                iface_settings.changed["color-scheme"].connect (() => {
                    dark_mode = (iface_settings.get_string ("color-scheme").down () == "prefer-dark");
                    state_updated ();
                });
                dark_mode = (iface_settings.get_string ("color-scheme").down () == "prefer-dark");
            }
            var s_col = src.lookup ("org.gnome.settings-daemon.plugins.color", true);
            if (s_col != null && s_col.has_key ("night-light-enabled")) {
                color_settings = new GLib.Settings ("org.gnome.settings-daemon.plugins.color");
                color_settings.changed["night-light-enabled"].connect (() => {
                    night_light = color_settings.get_boolean ("night-light-enabled");
                    state_updated ();
                });
                night_light = color_settings.get_boolean ("night-light-enabled");
            }
            var s_notif = src.lookup ("io.elementary.notifications", true);
            if (s_notif != null && s_notif.has_key ("do-not-disturb")) {
                notif_settings = new GLib.Settings ("io.elementary.notifications");
                notif_settings.changed["do-not-disturb"].connect (() => {
                    dnd_enabled = notif_settings.get_boolean ("do-not-disturb");
                    state_updated ();
                });
                dnd_enabled = notif_settings.get_boolean ("do-not-disturb");
            }
        }

        private void detect_backlight () {
            try {
                var dir = Dir.open ("/sys/class/backlight", 0);
                string? name;
                while ((name = dir.read_name ()) != null) {
                    string base_dir = Path.build_filename ("/sys/class/backlight", name);
                    string max_path = Path.build_filename (base_dir, "max_brightness");
                    string cur_path = Path.build_filename (base_dir, "brightness");
                    if (FileUtils.test (max_path, FileTest.IS_REGULAR) &&
                        FileUtils.test (cur_path, FileTest.IS_REGULAR)) {
                        string max_s = "";
                        if (FileUtils.get_contents (max_path, out max_s)) {
                            int mv = int.parse (max_s.strip ());
                            if (mv > 0) {
                                backlight_dir = base_dir;
                                backlight_max = mv;
                                has_brightness = true;
                                break;
                            }
                        }
                    }
                }
            } catch (Error e) {
                has_brightness = false;
            }
        }

        private void setup_config_watch () {
            string dir_path = Path.build_filename (Environment.get_user_config_dir (), "pantheon-plus");
            config_path = Path.build_filename (dir_path, "settings.conf");
            DirUtils.create_with_parents (dir_path, 0755);

            try {
                config_monitor = File.new_for_path (dir_path).monitor_directory (FileMonitorFlags.WATCH_MOVES, null);
                config_monitor.changed.connect ((f, other, ev) => {
                    bool match = (f != null && f.get_basename () == "settings.conf") ||
                                 (other != null && other.get_basename () == "settings.conf");
                    if (match) {
                        reload_config ();
                    }
                });
            } catch (Error e) {
                // ignore
            }
        }

        public void reload_config () {
            bool enabled = false;
            try {
                string contents = "";
                if (FileUtils.test (config_path, FileTest.IS_REGULAR) &&
                    FileUtils.get_contents (config_path, out contents)) {
                    foreach (var raw in contents.split ("\n")) {
                        string line = raw.strip ();
                        if (line.length == 0 || line.has_prefix ("#") || line.has_prefix (";")) {
                            continue;
                        }
                        int eq = line.index_of_char ('=');
                        if (eq <= 0) {
                            continue;
                        }
                        string k = line.substring (0, eq).strip ().down ();
                        string v = line.substring (eq + 1).strip ().down ();
                        if (k == "control_center_enabled") {
                            enabled = (v == "true" || v == "1" || v == "yes" || v == "on");
                        }
                    }
                }
            } catch (Error e) {
                // ignore
            }
            if (enabled != control_center_enabled) {
                control_center_enabled = enabled;
                config_changed ();
            }
        }

        private static string run_sync (string[] argv) {
            try {
                string stdout_buf = "";
                string stderr_buf = "";
                int status = 0;
                Process.spawn_sync (
                    null,
                    argv,
                    Environ.get (),
                    SpawnFlags.SEARCH_PATH,
                    null,
                    out stdout_buf,
                    out stderr_buf,
                    out status
                );
                return stdout_buf.strip ();
            } catch (Error e) {
                return "";
            }
        }

        private static void run_async_fire (string[] argv) {
            try {
                Process.spawn_async (
                    null,
                    argv,
                    Environ.get (),
                    SpawnFlags.SEARCH_PATH | SpawnFlags.STDOUT_TO_DEV_NULL | SpawnFlags.STDERR_TO_DEV_NULL,
                    null,
                    null
                );
            } catch (Error e) {
                // ignore
            }
        }

        private static string? resolve_tool (string name) {
            string local_p = Path.build_filename (Environment.get_home_dir (), ".local", "bin", name);
            if (FileUtils.test (local_p, FileTest.IS_EXECUTABLE)) {
                return local_p;
            }
            string usr_local_p = Path.build_filename ("/usr/local/bin", name);
            if (FileUtils.test (usr_local_p, FileTest.IS_EXECUTABLE)) {
                return usr_local_p;
            }
            return Environment.find_program_in_path (name);
        }

        public void refresh_all () {
            // Wi-Fi (use --rescan no so opening Control Center never blocks 1.5s+ on active Wi-Fi scan)
            string wifi_radio = run_sync ({ "nmcli", "radio", "wifi" }).down ();
            wifi_enabled = (wifi_radio == "enabled");
            if (wifi_enabled) {
                string active_ssids = run_sync ({ "nmcli", "-t", "-f", "ACTIVE,SSID", "dev", "wifi", "list", "--rescan", "no" });
                string found_ssid = "已开启";
                foreach (var ln in active_ssids.split ("\n")) {
                    if (ln.has_prefix ("yes:") || ln.has_prefix ("是:")) {
                        int idx = ln.index_of_char (':');
                        if (idx >= 0 && idx + 1 < ln.length) {
                            string s = ln.substring (idx + 1).strip ();
                            if (s.length > 0) {
                                found_ssid = s;
                                break;
                            }
                        }
                    }
                }
                wifi_ssid = found_ssid;
            } else {
                wifi_ssid = "已关闭";
            }

            // Bluetooth
            string bt_info = run_sync ({ "bluetoothctl", "show" });
            bt_enabled = bt_info.contains ("Powered: yes");

            // Settings-backed toggles
            if (iface_settings != null) {
                dark_mode = (iface_settings.get_string ("color-scheme").down () == "prefer-dark");
            }
            if (color_settings != null) {
                night_light = color_settings.get_boolean ("night-light-enabled");
            }
            if (notif_settings != null) {
                dnd_enabled = notif_settings.get_boolean ("do-not-disturb");
            }

            // Caffeine
            string caff_bin = resolve_tool ("pantheon-caffeine") ?? "pantheon-caffeine";
            string caff_out = run_sync ({ caff_bin, "status", "--json" });
            caffeine_active = caff_out.contains ("\"active\": true") || caff_out.contains ("\"active\":true");

            // Brightness
            if (has_brightness && backlight_dir.length > 0 && backlight_max > 0) {
                try {
                    string cur_s = "";
                    if (FileUtils.get_contents (Path.build_filename (backlight_dir, "brightness"), out cur_s)) {
                        double v = (double) int.parse (cur_s.strip ()) / (double) backlight_max;
                        brightness = v.clamp (0.05, 1.0);
                    }
                } catch (Error e) {
                    // ignore
                }
            } else {
                // Fallback via gsd-power D-Bus
                refresh_gsd_brightness ();
            }

            // Volume via wpctl (PipeWire) or pactl (PulseAudio)
            string wp_out = run_sync ({ "wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@" });
            if (wp_out.has_prefix ("Volume:")) {
                muted = wp_out.contains ("[MUTED]");
                string num_s = wp_out.replace ("Volume:", "").replace ("[MUTED]", "").strip ();
                double parsed = 0.5;
                if (double.try_parse (num_s, out parsed)) {
                    volume = parsed.clamp (0.0, 1.0);
                }
            } else {
                string pa_mute = run_sync ({ "pactl", "get-sink-mute", "@DEFAULT_SINK@" }).down ();
                muted = pa_mute.contains ("yes") || pa_mute.contains ("是");
                string pa_vol = run_sync ({ "pactl", "get-sink-volume", "@DEFAULT_SINK@" });
                int pct_idx = pa_vol.index_of_char ('%');
                if (pct_idx > 0) {
                    int start = pct_idx - 1;
                    while (start > 0 && pa_vol[start - 1].isdigit ()) {
                        start--;
                    }
                    int pct = int.parse (pa_vol.substring (start, pct_idx - start));
                    volume = ((double) pct / 100.0).clamp (0.0, 1.0);
                }
            }

            // MPRIS active media player
            refresh_mpris ();
            state_updated ();
        }

        private void refresh_gsd_brightness () {
            try {
                var bus = Bus.get_sync (BusType.SESSION);
                var reply = bus.call_sync (
                    "org.gnome.SettingsDaemon.Power",
                    "/org/gnome/SettingsDaemon/Power",
                    "org.freedesktop.DBus.Properties",
                    "Get",
                    new Variant ("(ss)", "org.gnome.SettingsDaemon.Power.Screen", "Brightness"),
                    new VariantType ("(v)"),
                    DBusCallFlags.NONE,
                    500
                );
                var inner = reply.get_child_value (0).get_variant ();
                int pct = inner.get_int32 ();
                if (pct >= 0) {
                    has_brightness = true;
                    brightness = ((double) pct / 100.0).clamp (0.05, 1.0);
                }
            } catch (Error e) {
                // no hardware brightness
            }
        }

        private void refresh_mpris () {
            media = MediaState () {
                active = false,
                playing = false,
                bus_name = "",
                title = "暂无播放",
                artist = "媒体控制"
            };
            try {
                var bus = Bus.get_sync (BusType.SESSION);
                var names_reply = bus.call_sync (
                    "org.freedesktop.DBus",
                    "/org/freedesktop/DBus",
                    "org.freedesktop.DBus",
                    "ListNames",
                    null,
                    new VariantType ("(as)"),
                    DBusCallFlags.NONE,
                    500
                );
                var iter = names_reply.get_child_value (0).iterator ();
                string? name = null;
                string fallback_bus = "";
                while (iter.next ("s", out name)) {
                    if (name == null || !name.has_prefix ("org.mpris.MediaPlayer2.")) {
                        continue;
                    }
                    if (fallback_bus == "") {
                        fallback_bus = name;
                    }
                    var st = query_mpris_player (bus, name);
                    if (st.playing) {
                        media = st;
                        return;
                    }
                    if (!media.active && st.active) {
                        media = st;
                    }
                }
            } catch (Error e) {
                // ignore
            }
        }

        private MediaState query_mpris_player (DBusConnection bus, string bus_name) {
            var st = MediaState () {
                active = true,
                playing = false,
                bus_name = bus_name,
                title = "正在播放",
                artist = ""
            };
            try {
                var reply = bus.call_sync (
                    bus_name,
                    "/org/mpris/MediaPlayer2",
                    "org.freedesktop.DBus.Properties",
                    "GetAll",
                    new Variant ("(s)", "org.mpris.MediaPlayer2.Player"),
                    new VariantType ("(a{sv})"),
                    DBusCallFlags.NONE,
                    400
                );
                var dict = reply.get_child_value (0);
                var pb = dict.lookup_value ("PlaybackStatus", VariantType.STRING);
                if (pb != null) {
                    st.playing = (pb.get_string ().down () == "playing");
                }
                var meta = dict.lookup_value ("Metadata", new VariantType ("a{sv}"));
                if (meta != null) {
                    var t = meta.lookup_value ("xesam:title", VariantType.STRING);
                    if (t != null && t.get_string ().strip ().length > 0) {
                        st.title = t.get_string ().strip ();
                    }
                    var a = meta.lookup_value ("xesam:artist", VariantType.STRING_ARRAY);
                    if (a != null && a.n_children () > 0) {
                        st.artist = a.get_child_value (0).get_string ().strip ();
                    }
                }
            } catch (Error e) {
                st.active = false;
            }
            return st;
        }

        public void toggle_wifi () {
            wifi_enabled = !wifi_enabled;
            wifi_ssid = wifi_enabled ? "正在开启..." : "已关闭";
            run_async_fire ({ "nmcli", "radio", "wifi", wifi_enabled ? "on" : "off" });
            state_updated ();
        }

        public void toggle_bluetooth () {
            bt_enabled = !bt_enabled;
            run_async_fire ({ "bluetoothctl", "power", bt_enabled ? "on" : "off" });
            state_updated ();
        }

        public void toggle_dnd () {
            dnd_enabled = !dnd_enabled;
            if (notif_settings != null) {
                notif_settings.set_boolean ("do-not-disturb", dnd_enabled);
            }
            state_updated ();
        }

        public void toggle_night_light () {
            night_light = !night_light;
            if (color_settings != null) {
                color_settings.set_boolean ("night-light-enabled", night_light);
            }
            state_updated ();
        }

        public void toggle_caffeine () {
            caffeine_active = !caffeine_active;
            string caff_bin = resolve_tool ("pantheon-caffeine") ?? "pantheon-caffeine";
            if (caffeine_active) {
                int dur = 0;
                string mode = "idle-sleep";
                try {
                    string contents = "";
                    if (FileUtils.test (config_path, FileTest.IS_REGULAR) &&
                        FileUtils.get_contents (config_path, out contents)) {
                        foreach (var raw in contents.split ("\n")) {
                            string line = raw.strip ();
                            if (line.length == 0 || line.has_prefix ("#") || line.has_prefix (";")) continue;
                            int eq = line.index_of_char ('=');
                            if (eq <= 0) continue;
                            string k = line.substring (0, eq).strip ().down ();
                            string v = line.substring (eq + 1).strip ();
                            if (k == "caffeine_duration_minutes" || k == "caffeine_duration_min") {
                                dur = int.parse (v);
                            } else if (k == "caffeine_mode" && (v == "idle-sleep" || v == "sleep-only")) {
                                mode = v;
                            }
                        }
                    }
                } catch (Error e) {}
                run_async_fire ({ caff_bin, "on", "--duration", dur.to_string (), "--mode", mode });
            } else {
                run_async_fire ({ caff_bin, "off" });
            }
            state_updated ();
        }

        public void toggle_dark_mode () {
            dark_mode = !dark_mode;
            if (iface_settings != null) {
                iface_settings.set_string ("color-scheme", dark_mode ? "prefer-dark" : "default");
            }
            // Also update elementary AccountsService PrefersColorScheme (0=light, 1=dark)
            try {
                var sys_bus = Bus.get_sync (BusType.SYSTEM);
                string user_path = "/org/freedesktop/Accounts/User%u".printf ((uint) Posix.getuid ());
                sys_bus.call.begin (
                    "org.freedesktop.Accounts",
                    user_path,
                    "org.freedesktop.DBus.Properties",
                    "Set",
                    new Variant ("(ssv)", "io.elementary.pantheon.AccountsService", "PrefersColorScheme", new Variant.int32 (dark_mode ? 1 : 0)),
                    null,
                    DBusCallFlags.NONE,
                    1500,
                    null
                );
            } catch (Error e) {
                // best effort
            }
            state_updated ();
        }

        public void set_brightness_fraction (double frac) {
            brightness = frac.clamp (0.05, 1.0);
            int pct = (int) Math.round (brightness * 100.0);
            try {
                var bus = Bus.get_sync (BusType.SESSION);
                bus.call.begin (
                    "org.gnome.SettingsDaemon.Power",
                    "/org/gnome/SettingsDaemon/Power",
                    "org.freedesktop.DBus.Properties",
                    "Set",
                    new Variant ("(ssv)", "org.gnome.SettingsDaemon.Power.Screen", "Brightness", new Variant.int32 (pct)),
                    null,
                    DBusCallFlags.NONE,
                    800,
                    null
                );
            } catch (Error e) {
                // fallback to brightnessctl if available
                run_async_fire ({ "brightnessctl", "set", "%d%%".printf (pct) });
            }
        }

        public void set_volume_fraction (double frac) {
            volume = frac.clamp (0.0, 1.0);
            int pct = (int) Math.round (volume * 100.0);
            if (Environment.find_program_in_path ("wpctl") != null) {
                run_async_fire ({ "wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "%d%%".printf (pct) });
            } else {
                run_async_fire ({ "pactl", "set-sink-volume", "@DEFAULT_SINK@", "%d%%".printf (pct) });
            }
        }

        public void toggle_mute () {
            muted = !muted;
            if (Environment.find_program_in_path ("wpctl") != null) {
                run_async_fire ({ "wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle" });
            } else {
                run_async_fire ({ "pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle" });
            }
            state_updated ();
        }

        public void mpris_command (string method_name) {
            if (!media.active || media.bus_name.length == 0) {
                return;
            }
            try {
                var bus = Bus.get_sync (BusType.SESSION);
                bus.call.begin (
                    media.bus_name,
                    "/org/mpris/MediaPlayer2",
                    "org.mpris.MediaPlayer2.Player",
                    method_name,
                    null,
                    null,
                    DBusCallFlags.NONE,
                    800,
                    null,
                    (o, r) => {
                        Timeout.add (180, () => {
                            refresh_mpris ();
                            state_updated ();
                            return Source.REMOVE;
                        });
                    }
                );
            } catch (Error e) {
                // ignore
            }
        }

        public void trigger_screenshot () {
            string? snip_trigger = resolve_tool ("pantheon-snip-trigger");
            if (snip_trigger != null) {
                run_async_fire ({ snip_trigger });
                return;
            }
            string? snip_bin = resolve_tool ("pantheon-snip");
            if (snip_bin != null) {
                run_async_fire ({ snip_bin });
            } else {
                run_async_fire ({ "io.elementary.screenshot" });
            }
        }

        public void trigger_clipboard () {
            string local_ui = Path.build_filename (Environment.get_home_dir (), ".local", "bin", "pantheon-clip-ui");
            if (FileUtils.test (local_ui, FileTest.IS_EXECUTABLE)) {
                run_async_fire ({ local_ui });
            } else if (Environment.find_program_in_path ("pantheon-clip-ui") != null) {
                run_async_fire ({ "pantheon-clip-ui" });
            } else {
                run_async_fire ({ "pantheon-clip" });
            }
        }

        public void trigger_overview () {
            run_async_fire ({
                "gdbus", "call", "--session",
                "--dest", "org.pantheon.gala",
                "--object-path", "/org/pantheon/gala",
                "--method", "org.pantheon.gala.PerformAction", "1"
            });
        }

        public void open_settings () {
            if (Environment.find_program_in_path ("io.elementary.settings") != null) {
                run_async_fire ({ "io.elementary.settings", "settings://personal/pantheon-plus" });
            } else {
                string plus_bin = resolve_tool ("pantheon-plus") ?? "pantheon-plus";
                run_async_fire ({ plus_bin });
            }
        }

        public void lock_screen () {
            run_async_fire ({ "loginctl", "lock-session" });
        }

        public void open_power_dialog () {
            // Invoke elementary's native EndSessionDialog via Gala / gnome-session
            run_async_fire ({
                "gdbus", "call", "--session",
                "--dest", "org.gnome.SessionManager",
                "--object-path", "/org/gnome/SessionManager",
                "--method", "org.gnome.SessionManager.Shutdown"
            });
        }

        public void logout_session () {
            run_async_fire ({
                "gdbus", "call", "--session",
                "--dest", "org.gnome.SessionManager",
                "--object-path", "/org/gnome/SessionManager",
                "--method", "org.gnome.SessionManager.Logout", "0"
            });
        }
    }
}
