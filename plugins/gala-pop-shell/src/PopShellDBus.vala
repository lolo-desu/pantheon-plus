/*
 * Copyright (C) 2026 Milo / Pantheon Tools
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Session D-Bus service implementing com.System76.PopShell at /com/System76/PopShell
 * for pop-launcher's pop_shell window switcher plugin.
 *
 * Protocol (verified against pop-launcher 1.12.0 plugins/src/pop_shell/mod.rs
 * plus Pantheon window-highlight preview extensions):
 *   - WindowList ()                  -> a((uu)sss)  // ((gen, id), title, description, desktop_entry)
 *   - WindowFocus ((uu) entity)      -> ()
 *   - WindowQuit  ((uu) entity)      -> ()
 *   - WindowHighlight ((uu) entity)  -> ()
 *   - ClearHighlight ()              -> ()
 */

namespace GalaPopShell {

    public struct WindowEntity {
        public uint32 gen;
        public uint32 id;
    }

    public struct WindowItem {
        public WindowEntity entity;
        public string name;
        public string description;
        public string desktop_entry;
    }

    [DBus (name = "com.System76.PopShell")]
    public class PopShellDBus : GLib.Object {
        public const string BUS_NAME = "com.System76.PopShell";
        public const string OBJECT_PATH = "/com/System76/PopShell";

        private unowned Gala.WindowManager? wm;
        private WindowHighlightOverlay? highlight_overlay = null;
        private uint32 generation = 1;
        private uint32 next_id = 1;

        private HashTable<uint64?, unowned Meta.Window> entity_to_window;
        private HashTable<unowned Meta.Window, uint64?> window_to_entity;
        private HashTable<unowned Meta.Window, ulong> unmanaged_handlers;

        public PopShellDBus (Gala.WindowManager wm) {
            this.wm = wm;
            highlight_overlay = new WindowHighlightOverlay (wm);
            entity_to_window = new HashTable<uint64?, unowned Meta.Window> (uint64_hash, uint64_equal);
            window_to_entity = new HashTable<unowned Meta.Window, uint64?> (direct_hash, direct_equal);
            unmanaged_handlers = new HashTable<unowned Meta.Window, ulong> (direct_hash, direct_equal);
        }

        [DBus (visible = false)]
        public void cleanup () {
            if (highlight_overlay != null) {
                highlight_overlay.clear ();
                highlight_overlay.destroy ();
                highlight_overlay = null;
            }

            var iter = HashTableIter<unowned Meta.Window, ulong> (unmanaged_handlers);
            unowned Meta.Window w;
            ulong handler_id;
            while (iter.next (out w, out handler_id)) {
                if (handler_id != 0 && SignalHandler.is_connected (w, handler_id)) {
                    w.disconnect (handler_id);
                }
            }
            unmanaged_handlers.remove_all ();
            window_to_entity.remove_all ();
            entity_to_window.remove_all ();
            wm = null;
        }

        public WindowItem[] window_list () throws DBusError, IOError {
            if (wm == null) {
                return new WindowItem[0];
            }

            unowned Meta.Display display = wm.get_display ();
            unowned Meta.WorkspaceManager ws_mgr = display.get_workspace_manager ();
            int n_workspaces = ws_mgr.get_n_workspaces ();
            int active_ws_idx = ws_mgr.get_active_workspace_index ();

            var tab_list = display.get_tab_list (Meta.TabList.NORMAL, null);
            var items = new GenericArray<WindowItem?> ();

            foreach (unowned Meta.Window w in tab_list) {
                if (!should_include_window (w)) {
                    continue;
                }

                WindowEntity entity = ensure_tracked (w);

                string app_name;
                string desktop_entry;
                resolve_app_metadata (w, out app_name, out desktop_entry);

                unowned string? raw_title = w.get_title ();
                string title = (raw_title != null && raw_title.strip ().length > 0)
                    ? raw_title.strip ()
                    : (app_name.length > 0 ? app_name : "Window");

                string description = app_name;
                if (n_workspaces > 1 && !w.is_on_all_workspaces ()) {
                    unowned Meta.Workspace? ws = w.get_workspace ();
                    if (ws != null) {
                        int ws_idx = ws.index ();
                        if (ws_idx >= 0 && ws_idx != active_ws_idx) {
                            string ws_label = (is_zh_locale () ? "工作区 %d" : "Workspace %d").printf (ws_idx + 1);
                            description = (app_name.length > 0)
                                ? "%s · %s".printf (app_name, ws_label)
                                : ws_label;
                        }
                    }
                }

                items.add (WindowItem () {
                    entity = entity,
                    name = title,
                    description = description,
                    desktop_entry = desktop_entry
                });
            }

            int count = (int) items.length;
            if (count <= 0) {
                return new WindowItem[0];
            }

            WindowItem[] result = new WindowItem[count];
            for (int i = 0; i < count; i++) {
                result[i] = items[i];
            }
            return result;
        }

        public void window_focus (WindowEntity entity) throws DBusError, IOError {
            if (highlight_overlay != null) {
                highlight_overlay.clear ();
            }

            if (wm == null) {
                return;
            }

            unowned Meta.Window? w = lookup_live_window (entity);
            if (w == null) {
                debug ("gala-pop-shell: WindowFocus ignored for unknown entity (%u, %u)", entity.gen, entity.id);
                return;
            }

            unowned Meta.Display display = wm.get_display ();
            uint32 timestamp = display.get_current_time_roundtrip ();

            if (w.minimized) {
                w.unminimize ();
            }

            if (w.is_on_all_workspaces ()) {
                w.activate (timestamp);
            } else {
                unowned Meta.Workspace? ws = w.get_workspace ();
                if (ws != null) {
                    ws.activate_with_focus (w, timestamp);
                } else {
                    w.activate (timestamp);
                }
            }
        }

        public void window_quit (WindowEntity entity) throws DBusError, IOError {
            if (highlight_overlay != null) {
                highlight_overlay.clear ();
            }

            if (wm == null) {
                return;
            }

            unowned Meta.Window? w = lookup_live_window (entity);
            if (w == null) {
                debug ("gala-pop-shell: WindowQuit ignored for unknown entity (%u, %u)", entity.gen, entity.id);
                return;
            }

            uint32 timestamp = wm.get_display ().get_current_time_roundtrip ();
            w.@delete (timestamp);
        }

        public void window_highlight (WindowEntity entity) throws DBusError, IOError {
            if (wm == null || highlight_overlay == null) {
                return;
            }

            unowned Meta.Window? w = lookup_live_window (entity);
            if (w == null || w.minimized || w.is_hidden ()) {
                highlight_overlay.clear ();
                return;
            }

            unowned Meta.Workspace? active_ws = wm.get_display ().get_workspace_manager ().get_active_workspace ();
            if (active_ws != null && !w.located_on_workspace (active_ws)) {
                highlight_overlay.clear ();
                return;
            }

            highlight_overlay.show_window (w);
        }

        public void clear_highlight () throws DBusError, IOError {
            if (highlight_overlay != null) {
                highlight_overlay.clear ();
            }
        }

        private WindowEntity ensure_tracked (Meta.Window w) {
            uint64? existing = window_to_entity.lookup (w);
            if (existing != null) {
                return key_to_entity (existing);
            }

            uint32 id = next_id++;
            if (next_id == 0) {
                generation++;
                next_id = 1;
            }

            uint64 key = entity_to_key (generation, id);
            entity_to_window.insert (key, w);
            window_to_entity.insert (w, key);

            ulong handler_id = w.unmanaged.connect (on_window_unmanaged);
            unmanaged_handlers.insert (w, handler_id);

            return WindowEntity () {
                gen = generation,
                id = id
            };
        }

        private void on_window_unmanaged (Meta.Window w) {
            uint64? key = window_to_entity.lookup (w);
            if (key != null) {
                entity_to_window.remove (key);
            }
            window_to_entity.remove (w);

            ulong handler_id = unmanaged_handlers.lookup (w);
            unmanaged_handlers.remove (w);
            if (handler_id != 0 && SignalHandler.is_connected (w, handler_id)) {
                w.disconnect (handler_id);
            }
        }

        private unowned Meta.Window? lookup_live_window (WindowEntity entity) {
            uint64 key = entity_to_key (entity.gen, entity.id);
            unowned Meta.Window? tracked = entity_to_window.lookup (key);
            if (tracked == null || wm == null) {
                return null;
            }

            // Double-check against Mutter's live window list so stale pointers are impossible
            var all_windows = wm.get_display ().list_all_windows ();
            foreach (unowned Meta.Window live in all_windows) {
                if (live == tracked) {
                    return live;
                }
            }

            // Clean up stale entry if unmanaged somehow was missed
            entity_to_window.remove (key);
            window_to_entity.remove (tracked);
            unmanaged_handlers.remove (tracked);
            return null;
        }

        private static bool should_include_window (Meta.Window w) {
            if (w.is_skip_taskbar () || w.is_override_redirect ()) {
                return false;
            }

            switch (w.get_window_type ()) {
                case Meta.WindowType.DESKTOP:
                case Meta.WindowType.DOCK:
                case Meta.WindowType.SPLASHSCREEN:
                case Meta.WindowType.TOOLTIP:
                case Meta.WindowType.DND:
                case Meta.WindowType.NOTIFICATION:
                case Meta.WindowType.OVERRIDE_OTHER:
                case Meta.WindowType.MENU:
                case Meta.WindowType.DROPDOWN_MENU:
                case Meta.WindowType.POPUP_MENU:
                case Meta.WindowType.COMBO:
                    return false;
                default:
                    break;
            }

            if (is_excluded_chrome_id (w.get_gtk_application_id ()) ||
                is_excluded_chrome_id (w.get_wm_class ()) ||
                is_excluded_chrome_id (w.get_wm_class_instance ()) ||
                is_excluded_chrome_id (w.get_sandboxed_app_id ())) {
                return false;
            }

            return true;
        }

        private static bool is_excluded_chrome_id (string? raw) {
            if (raw == null || raw.length == 0) {
                return false;
            }

            string id = raw.strip ().down ();
            if (id.has_suffix (".desktop")) {
                id = id.substring (0, id.length - 8);
            }

            switch (id) {
                case "io.elementary.wingpanel":
                case "wingpanel":
                case "io.elementary.dock":
                case "plank":
                case "io.elementary.notifications":
                case "io.elementary.pantheon.launcher":
                case "pantheon-launcher":
                case "io.elementary.pantheon.clip":
                case "pantheon-clip":
                case "gala-snip":
                case "pantheon-snip":
                case "io.pantheon.snip.pin":
                    return true;
                default:
                    return false;
            }
        }

        private static void resolve_app_metadata (
            Meta.Window w,
            out string app_name,
            out string desktop_entry
        ) {
            app_name = "";
            desktop_entry = "";

            unowned Gala.AppSystem app_sys = Gala.AppSystem.get_default ();
            unowned Gala.App? app = null;

            unowned string? gtk_id = w.get_gtk_application_id ();
            unowned string? sandbox_id = w.get_sandboxed_app_id ();
            unowned string? wm_class = w.get_wm_class ();
            unowned string? wm_inst = w.get_wm_class_instance ();

            if (gtk_id != null && gtk_id.length > 0) {
                app = lookup_by_id (app_sys, gtk_id);
            }
            if (app == null && sandbox_id != null && sandbox_id.length > 0) {
                app = lookup_by_id (app_sys, sandbox_id);
            }
            if (app == null && wm_class != null && wm_class.length > 0) {
                app = lookup_by_wmclass (app_sys, wm_class);
            }
            if (app == null && wm_inst != null && wm_inst.length > 0 && wm_inst != wm_class) {
                app = lookup_by_wmclass (app_sys, wm_inst);
            }

            if (app != null) {
                if (app.app_info != null) {
                    unowned string? info_id = app.app_info.get_id ();
                    if (info_id != null && info_id.length > 0) {
                        desktop_entry = info_id;
                    }
                    unowned string? info_name = app.app_info.get_display_name ();
                    if (info_name != null && info_name.length > 0) {
                        app_name = info_name;
                    }
                }
                if (desktop_entry.length == 0 && app.id != null && app.id.length > 0) {
                    desktop_entry = app.id.has_suffix (".desktop") ? app.id : app.id + ".desktop";
                }
                if (app_name.length == 0 && app.name != null && app.name.length > 0) {
                    app_name = app.name;
                }
            }

            // Fallback: check standard XDG application directories for <candidate>.desktop
            if (desktop_entry.length == 0) {
                string?[] candidates = { gtk_id, sandbox_id, wm_class, wm_inst };
                foreach (unowned string? cand in candidates) {
                    if (cand == null || cand.length == 0) {
                        continue;
                    }

                    DesktopAppInfo? info = try_load_desktop_info (cand);
                    if (info != null) {
                        unowned string? info_id = info.get_id ();
                        if (info_id != null && info_id.length > 0) {
                            desktop_entry = info_id;
                        }
                        if (app_name.length == 0) {
                            unowned string? info_name = info.get_display_name ();
                            if (info_name != null && info_name.length > 0) {
                                app_name = info_name;
                            }
                        }
                        break;
                    }
                }
            }

            if (app_name.length == 0) {
                if (wm_class != null && wm_class.length > 0) {
                    app_name = wm_class;
                } else if (gtk_id != null && gtk_id.length > 0) {
                    app_name = gtk_id;
                }
            }
        }

        private static unowned Gala.App? lookup_by_id (Gala.AppSystem app_sys, string id) {
            string with_suffix = id.has_suffix (".desktop") ? id : id + ".desktop";
            unowned Gala.App? app = app_sys.lookup_app (with_suffix);
            if (app != null) {
                return app;
            }
            string lower = with_suffix.down ();
            if (lower != with_suffix) {
                app = app_sys.lookup_app (lower);
                if (app != null) {
                    return app;
                }
            }
            return app_sys.guess_app_by_id (id);
        }

        private static unowned Gala.App? lookup_by_wmclass (Gala.AppSystem app_sys, string wm_class) {
            unowned Gala.App? app = app_sys.lookup_startup_wmclass (wm_class);
            if (app != null) {
                return app;
            }
            app = app_sys.lookup_desktop_wmclass (wm_class);
            if (app != null) {
                return app;
            }
            return lookup_by_id (app_sys, wm_class);
        }

        private static DesktopAppInfo? try_load_desktop_info (string raw_id) {
            string exact = raw_id.has_suffix (".desktop") ? raw_id : raw_id + ".desktop";
            var info = new DesktopAppInfo (exact);
            if (info != null) {
                return info;
            }

            string lower = exact.down ();
            if (lower != exact) {
                info = new DesktopAppInfo (lower);
                if (info != null) {
                    return info;
                }
            }

            return null;
        }

        private static bool is_zh_locale () {
            unowned string[] langs = Intl.get_language_names ();
            if (langs.length > 0 && langs[0] != null) {
                return langs[0].ascii_down ().has_prefix ("zh");
            }
            unowned string? env = Environment.get_variable ("LC_MESSAGES")
                ?? Environment.get_variable ("LC_ALL")
                ?? Environment.get_variable ("LANG");
            return env != null && env.ascii_down ().has_prefix ("zh");
        }

        private static inline uint64 entity_to_key (uint32 gen, uint32 id) {
            return ((uint64) gen << 32) | (uint64) id;
        }

        private static inline WindowEntity key_to_entity (uint64 key) {
            return WindowEntity () {
                gen = (uint32) (key >> 32),
                id = (uint32) (key & 0xffffffffU)
            };
        }

        private static uint uint64_hash (uint64? key) {
            if (key == null) {
                return 0;
            }
            uint64 v = (!) key;
            return (uint) (v ^ (v >> 32));
        }

        private static bool uint64_equal (uint64? a, uint64? b) {
            if (a == null || b == null) {
                return a == b;
            }
            uint64 va = (!) a;
            uint64 vb = (!) b;
            return va == vb;
        }
    }
}
