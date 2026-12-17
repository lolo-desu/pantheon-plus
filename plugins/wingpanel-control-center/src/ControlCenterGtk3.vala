/*
 * ControlCenterGtk3.vala — macOS-layout, Pantheon semi-skeuomorphic Control Center
 * indicator for GTK3 Wingpanel (8.0.x / X11).
 *
 * Placement: Uses Wingpanel.Indicator.SESSION (rightmost system indicator slot,
 * immediately beside the Clock — never mixed into third-party tray icons) and
 * suppresses elementary's duplicate quick-settings icon while enabled.
 *
 * Grid geometry (strict 4-column bento, cell = 64px, gap = 10px):
 *   2-col span = 64 + 10 + 64 = 138px
 *   4-col span = 138 + 10 + 138 = 286px
 */

namespace PantheonControlCenter {

    private const string CC_CSS_GTK3 = """
.pcc-root {
    padding: 10px 12px 12px 12px;
    background-color: transparent;
}

/* Sculpted Pantheon semi-skeuomorphic card / pill / circle */
.pcc-card,
button.pcc-pill-btn {
    border-radius: 18px;
    border: 1px solid rgba(0, 0, 0, 0.14);
    background-image: linear-gradient(to bottom, #ffffff, #f2f4f8);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.96),
        0 1px 2px rgba(0, 0, 0, 0.08),
        0 3px 6px rgba(0, 0, 0, 0.03);
    color: #1c1c1e;
}

button.pcc-pill-btn {
    border-radius: 32px;
    padding: 0 12px 0 10px;
    min-height: 62px;
}

.pcc-card {
    padding: 10px 12px;
}

.pcc-media-card {
    border-radius: 20px;
    padding: 10px 12px;
}

.pcc-root.pcc-dark .pcc-card,
.pcc-root.pcc-dark button.pcc-pill-btn {
    border: 1px solid rgba(0, 0, 0, 0.62);
    background-image: linear-gradient(to bottom, #3a3c43, #2f3137);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.10),
        0 1px 3px rgba(0, 0, 0, 0.34);
    color: #f2f2f7;
}

button.pcc-pill-btn:hover,
button.pcc-circle-btn:hover {
    background-image: linear-gradient(to bottom, #ffffff, #eceff4);
}

.pcc-root.pcc-dark button.pcc-pill-btn:hover,
.pcc-root.pcc-dark button.pcc-circle-btn:hover {
    background-image: linear-gradient(to bottom, #43454e, #363840);
}

button.pcc-pill-btn:active,
button.pcc-circle-btn:active {
    box-shadow: inset 0 1px 3px rgba(0, 0, 0, 0.18);
}

/* Circular icon wells inside pills & album-art well inside media card */
.pcc-icon-well {
    min-width: 38px;
    min-height: 38px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.12);
    background-image: linear-gradient(to bottom, rgba(0, 0, 0, 0.05), rgba(0, 0, 0, 0.02));
    box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.07);
    color: #3a3a3c;
}

.pcc-art-well {
    min-width: 40px;
    min-height: 40px;
    border-radius: 10px;
    border: 1px solid rgba(0, 0, 0, 0.14);
    background-image: linear-gradient(to bottom, #e8ecf2, #d8dee8);
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.72), 0 1px 2px rgba(0, 0, 0, 0.08);
    color: #3a3a3c;
}

.pcc-root.pcc-dark .pcc-icon-well {
    border: 1px solid rgba(255, 255, 255, 0.09);
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.10), rgba(255, 255, 255, 0.05));
    color: #e5e5ea;
}

.pcc-root.pcc-dark .pcc-art-well {
    border: 1px solid rgba(255, 255, 255, 0.09);
    background-image: linear-gradient(to bottom, #4b4e58, #3d4049);
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.10);
    color: #e5e5ea;
}

/* Active Blueberry semi-skeuomorphic state (higher specificity than .pcc-dark) */
.pcc-active .pcc-icon-well,
.pcc-root.pcc-dark .pcc-active .pcc-icon-well,
button.pcc-circle-btn.pcc-active,
.pcc-root.pcc-dark button.pcc-circle-btn.pcc-active {
    border: 1px solid rgba(13, 82, 191, 0.62);
    background-image: linear-gradient(to bottom, #59a9fa, #3689e6);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.44),
        0 1px 3px rgba(54, 137, 230, 0.36);
    color: #ffffff;
}

button.pcc-circle-btn.pcc-active:hover,
.pcc-root.pcc-dark button.pcc-circle-btn.pcc-active:hover {
    background-image: linear-gradient(to bottom, #64b1ff, #3e91ee);
}

button.pcc-circle-btn {
    min-width: 62px;
    min-height: 62px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.14);
    background-image: linear-gradient(to bottom, #ffffff, #f2f4f8);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.96),
        0 1px 2px rgba(0, 0, 0, 0.08),
        0 3px 6px rgba(0, 0, 0, 0.03);
    color: #1c1c1e;
    padding: 0;
}

.pcc-root.pcc-dark button.pcc-circle-btn {
    border: 1px solid rgba(0, 0, 0, 0.62);
    background-image: linear-gradient(to bottom, #3a3c43, #2f3137);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.10),
        0 1px 3px rgba(0, 0, 0, 0.34);
    color: #f2f2f7;
}

button.pcc-mini-btn {
    border-radius: 999px;
    border: 1px solid transparent;
    background: transparent;
    padding: 0;
    min-width: 30px;
    min-height: 30px;
    box-shadow: none;
    color: #1c1c1e;
}

.pcc-root.pcc-dark button.pcc-mini-btn {
    color: #f2f2f7;
}

button.pcc-mini-btn:hover {
    background-color: rgba(0, 0, 0, 0.07);
}

.pcc-root.pcc-dark button.pcc-mini-btn:hover {
    background-color: rgba(255, 255, 255, 0.11);
}

.pcc-dim-icon {
    opacity: 0.52;
}

.pcc-title {
    font-weight: 600;
    font-size: 12.5px;
}

.pcc-sub {
    font-size: 11px;
    opacity: 0.64;
}

.pcc-section-hdr {
    font-weight: 600;
    font-size: 11.5px;
    opacity: 0.72;
    margin-bottom: 2px;
}

/* Tactile semi-skeuomorphic Pantheon sliders (clean 0% end-cap, zero sliver) */
scale.pcc-scale {
    padding: 4px 0;
}

scale.pcc-scale trough {
    min-height: 14px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.14);
    background-image: linear-gradient(to bottom, rgba(0, 0, 0, 0.10), rgba(0, 0, 0, 0.05));
    box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.11);
}

.pcc-root.pcc-dark scale.pcc-scale trough {
    border: 1px solid rgba(0, 0, 0, 0.56);
    background-image: linear-gradient(to bottom, rgba(0, 0, 0, 0.36), rgba(0, 0, 0, 0.22));
}

scale.pcc-scale highlight {
    border-radius: 999px;
    border: none;
    background-image: linear-gradient(to bottom, #5caafb, #3689e6);
    box-shadow: inset 0 1px 0 0 rgba(255, 255, 255, 0.34);
}

scale.pcc-scale slider {
    min-width: 18px;
    min-height: 18px;
    margin: -3px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.22);
    background-image: linear-gradient(to bottom, #ffffff, #eaedf2);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.98),
        0 1px 3px rgba(0, 0, 0, 0.24);
}

.pcc-root.pcc-dark scale.pcc-scale slider {
    border: 1px solid rgba(0, 0, 0, 0.65);
    background-image: linear-gradient(to bottom, #f4f6fa, #d8dce4);
}

/* Compact footer session bar (Lock / Logout / Shutdown) */
.pcc-footer {
    border-radius: 14px;
    border: 1px solid rgba(0, 0, 0, 0.12);
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.80), rgba(240, 242, 246, 0.72));
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.85);
    padding: 3px;
}

.pcc-root.pcc-dark .pcc-footer {
    border: 1px solid rgba(0, 0, 0, 0.55);
    background-image: linear-gradient(to bottom, rgba(56, 58, 66, 0.82), rgba(44, 46, 52, 0.78));
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.08);
}

button.pcc-footer-btn {
    border-radius: 10px;
    border: 1px solid transparent;
    background: transparent;
    box-shadow: none;
    padding: 5px 8px;
    font-size: 11.5px;
    font-weight: 500;
    color: #1c1c1e;
}

.pcc-root.pcc-dark button.pcc-footer-btn {
    color: #f2f2f7;
}

button.pcc-footer-btn:hover {
    background-color: rgba(0, 0, 0, 0.06);
}

.pcc-root.pcc-dark button.pcc-footer-btn:hover {
    background-color: rgba(255, 255, 255, 0.09);
}
""";

    public class ControlCenterIndicator : Wingpanel.Indicator {
        private SystemBackend backend;
        private Gtk.CssProvider css_provider;
        private Gtk.Image panel_icon;
        private Gtk.Box? root_box = null;

        private Gtk.Button wifi_btn;
        private Gtk.Label wifi_sub_lbl;
        private Gtk.Button bt_btn;
        private Gtk.Button caff_btn;
        private Gtk.Button dnd_btn;
        private Gtk.Label dnd_sub_lbl;
        private Gtk.Button dark_btn;
        private Gtk.Button night_btn;

        private Gtk.Label media_title_lbl;
        private Gtk.Label media_artist_lbl;
        private Gtk.Image media_play_icon;

        private Gtk.Box brightness_card;
        private Gtk.Scale brightness_scale;
        private Gtk.Scale volume_scale;
        private Gtk.Image volume_icon;

        private bool syncing = false;

        public ControlCenterIndicator () {
            // Native rightmost system indicator slot (immediately left of Clock, never in tray)
            Object (code_name: Wingpanel.Indicator.SESSION);
        }

        construct {
            backend = new SystemBackend ();

            css_provider = new Gtk.CssProvider ();
            try {
                css_provider.load_from_data (CC_CSS_GTK3, -1);
                var screen = Gdk.Screen.get_default ();
                if (screen != null) {
                    Gtk.StyleContext.add_provider_for_screen (
                        screen,
                        css_provider,
                        Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION + 5
                    );
                }
            } catch (Error e) {
                warning ("wingpanel-control-center: CSS load failed: %s", e.message);
            }

            panel_icon = new Gtk.Image.from_icon_name ("control-center-symbolic", Gtk.IconSize.MENU);
            panel_icon.pixel_size = 16;

            visible = backend.control_center_enabled;
            sync_quick_settings_visibility ();

            var mgr = Wingpanel.IndicatorManager.get_default ();
            mgr.indicator_added.connect ((ind) => {
                if (ind != this && ind.code_name == Wingpanel.Indicator.QUICKSETTINGS) {
                    Idle.add (() => {
                        sync_quick_settings_visibility ();
                        return Source.REMOVE;
                    });
                }
            });

            // Deferred check in case quick-settings registers after us during startup
            Timeout.add (400, () => {
                sync_quick_settings_visibility ();
                return Source.REMOVE;
            });

            backend.config_changed.connect (() => {
                visible = backend.control_center_enabled;
                sync_quick_settings_visibility ();
            });
            backend.state_updated.connect (sync_ui);
        }

        private void sync_quick_settings_visibility () {
            var mgr = Wingpanel.IndicatorManager.get_default ();
            foreach (var ind in mgr.get_indicators ()) {
                if (ind != this && ind.code_name == Wingpanel.Indicator.QUICKSETTINGS) {
                    bool want_qs = !backend.control_center_enabled;
                    if (ind.visible != want_qs) {
                        ind.visible = want_qs;
                    }
                }
            }
        }

        public override Gtk.Widget get_display_widget () {
            return panel_icon;
        }

        public override Gtk.Widget? get_widget () {
            if (root_box != null) {
                return root_box;
            }

            // Total content width = 286px (+ 24px padding = 310px outer)
            root_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 10);
            root_box.get_style_context ().add_class ("pcc-root");
            root_box.width_request = 310;

            // === Top 4x3 strict homogeneous bento grid (every row & column pixel-aligned!) ===
            var top_grid = new Gtk.Grid ();
            top_grid.row_spacing = 10;
            top_grid.column_spacing = 10;
            top_grid.row_homogeneous = true;
            top_grid.column_homogeneous = true;

            wifi_btn = make_pill_toggle ("network-wireless-symbolic", "Wi-Fi", "未连接", out wifi_sub_lbl);
            wifi_btn.clicked.connect (() => backend.toggle_wifi ());
            top_grid.attach (wifi_btn, 0, 0, 2, 1);

            bt_btn = make_circle_toggle ("bluetooth-active-symbolic", "蓝牙");
            bt_btn.clicked.connect (() => backend.toggle_bluetooth ());
            top_grid.attach (bt_btn, 0, 1, 1, 1);

            caff_btn = make_circle_toggle ("pantheon-caffeine-symbolic", "咖啡因防休眠");
            caff_btn.clicked.connect (() => backend.toggle_caffeine ());
            top_grid.attach (caff_btn, 1, 1, 1, 1);

            dnd_btn = make_pill_toggle ("notification-disabled-symbolic", "勿扰专注", "已关闭", out dnd_sub_lbl);
            dnd_btn.clicked.connect (() => backend.toggle_dnd ());
            top_grid.attach (dnd_btn, 0, 2, 2, 1);

            var media_card = new Gtk.Box (Gtk.Orientation.VERTICAL, 6);
            media_card.get_style_context ().add_class ("pcc-card");
            media_card.get_style_context ().add_class ("pcc-media-card");

            var media_top = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 8);
            var media_art = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            media_art.get_style_context ().add_class ("pcc-art-well");
            media_art.halign = Gtk.Align.START;
            media_art.valign = Gtk.Align.CENTER;
            var note_img = new Gtk.Image.from_icon_name ("audio-x-generic-symbolic", Gtk.IconSize.MENU);
            note_img.halign = Gtk.Align.CENTER;
            note_img.valign = Gtk.Align.CENTER;
            media_art.pack_start (note_img, true, true, 0);

            var media_text = new Gtk.Box (Gtk.Orientation.VERTICAL, 1);
            media_text.valign = Gtk.Align.CENTER;
            media_title_lbl = new Gtk.Label ("暂无播放");
            media_title_lbl.xalign = 0.0f;
            media_title_lbl.ellipsize = Pango.EllipsizeMode.END;
            media_title_lbl.max_width_chars = 9;
            media_title_lbl.get_style_context ().add_class ("pcc-title");
            media_artist_lbl = new Gtk.Label ("媒体控制");
            media_artist_lbl.xalign = 0.0f;
            media_artist_lbl.ellipsize = Pango.EllipsizeMode.END;
            media_artist_lbl.max_width_chars = 10;
            media_artist_lbl.get_style_context ().add_class ("pcc-sub");
            media_text.pack_start (media_title_lbl, false, false, 0);
            media_text.pack_start (media_artist_lbl, false, false, 0);
            media_top.pack_start (media_art, false, false, 0);
            media_top.pack_start (media_text, true, true, 0);
            media_card.pack_start (media_top, true, true, 0);

            var media_ctrls = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 4);
            media_ctrls.halign = Gtk.Align.CENTER;
            var prev_btn = make_mini_icon_btn ("media-skip-backward-symbolic", "上一曲");
            prev_btn.clicked.connect (() => backend.mpris_command ("Previous"));
            var play_btn = new Gtk.Button ();
            play_btn.get_style_context ().add_class ("pcc-mini-btn");
            media_play_icon = new Gtk.Image.from_icon_name ("media-playback-start-symbolic", Gtk.IconSize.MENU);
            play_btn.add (media_play_icon);
            play_btn.clicked.connect (() => backend.mpris_command ("PlayPause"));
            var next_btn = make_mini_icon_btn ("media-skip-forward-symbolic", "下一曲");
            next_btn.clicked.connect (() => backend.mpris_command ("Next"));
            media_ctrls.pack_start (prev_btn, false, false, 0);
            media_ctrls.pack_start (play_btn, false, false, 0);
            media_ctrls.pack_start (next_btn, false, false, 0);
            media_card.pack_end (media_ctrls, false, false, 0);

            top_grid.attach (media_card, 2, 0, 2, 2);

            dark_btn = make_circle_toggle ("weather-clear-night-symbolic", "深色外观");
            dark_btn.clicked.connect (() => backend.toggle_dark_mode ());
            top_grid.attach (dark_btn, 2, 2, 1, 1);

            night_btn = make_circle_toggle ("night-light-symbolic", "护眼夜间模式");
            night_btn.clicked.connect (() => backend.toggle_night_light ());
            top_grid.attach (night_btn, 3, 2, 1, 1);

            root_box.pack_start (top_grid, false, false, 0);

            // === Brightness slider capsule (286px) ===
            brightness_card = new Gtk.Box (Gtk.Orientation.VERTICAL, 4);
            brightness_card.get_style_context ().add_class ("pcc-card");
            var br_hdr = new Gtk.Label ("显示器亮度");
            br_hdr.xalign = 0.0f;
            br_hdr.get_style_context ().add_class ("pcc-section-hdr");
            var br_row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 8);
            var br_lo = new Gtk.Image.from_icon_name ("display-brightness-symbolic", Gtk.IconSize.MENU);
            br_lo.pixel_size = 13;
            br_lo.get_style_context ().add_class ("pcc-dim-icon");
            brightness_scale = new Gtk.Scale.with_range (Gtk.Orientation.HORIZONTAL, 0.05, 1.0, 0.02);
            brightness_scale.draw_value = false;
            brightness_scale.get_style_context ().add_class ("pcc-scale");
            brightness_scale.value_changed.connect (() => {
                if (!syncing) {
                    backend.set_brightness_fraction (brightness_scale.get_value ());
                }
            });
            var br_hi = new Gtk.Image.from_icon_name ("display-brightness-symbolic", Gtk.IconSize.MENU);
            br_hi.pixel_size = 16;
            br_row.pack_start (br_lo, false, false, 0);
            br_row.pack_start (brightness_scale, true, true, 0);
            br_row.pack_start (br_hi, false, false, 0);
            brightness_card.pack_start (br_hdr, false, false, 0);
            brightness_card.pack_start (br_row, false, false, 0);
            root_box.pack_start (brightness_card, false, false, 0);

            // === Sound volume slider capsule (286px) ===
            var vol_card = new Gtk.Box (Gtk.Orientation.VERTICAL, 4);
            vol_card.get_style_context ().add_class ("pcc-card");
            var vol_hdr = new Gtk.Label ("声音");
            vol_hdr.xalign = 0.0f;
            vol_hdr.get_style_context ().add_class ("pcc-section-hdr");
            var vol_row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 8);
            var mute_btn = new Gtk.Button ();
            mute_btn.get_style_context ().add_class ("pcc-mini-btn");
            volume_icon = new Gtk.Image.from_icon_name ("audio-volume-medium-symbolic", Gtk.IconSize.MENU);
            mute_btn.add (volume_icon);
            mute_btn.clicked.connect (() => backend.toggle_mute ());
            volume_scale = new Gtk.Scale.with_range (Gtk.Orientation.HORIZONTAL, 0.0, 1.0, 0.02);
            volume_scale.draw_value = false;
            volume_scale.get_style_context ().add_class ("pcc-scale");
            volume_scale.value_changed.connect (() => {
                if (!syncing) {
                    backend.set_volume_fraction (volume_scale.get_value ());
                }
            });
            vol_row.pack_start (mute_btn, false, false, 0);
            vol_row.pack_start (volume_scale, true, true, 0);
            vol_card.pack_start (vol_hdr, false, false, 0);
            vol_card.pack_start (vol_row, false, false, 0);
            root_box.pack_start (vol_card, false, false, 0);

            // === Bottom 4 circular utility buttons (4*64 + 3*10 = 286px exact!) ===
            var bottom_row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 10);
            bottom_row.homogeneous = true;
            var snip_btn = make_circle_toggle ("applets-screenshooter-symbolic", "冻结截屏 (Win+Shift+S)");
            snip_btn.clicked.connect (() => {
                close ();
                Timeout.add (120, () => { backend.trigger_screenshot (); return Source.REMOVE; });
            });
            var clip_btn = make_circle_toggle ("edit-paste-symbolic", "剪贴板历史 (Win+V)");
            clip_btn.clicked.connect (() => {
                close ();
                backend.trigger_clipboard ();
            });
            var ov_btn = make_circle_toggle ("view-grid-symbolic", "多任务视图");
            ov_btn.clicked.connect (() => {
                close ();
                backend.trigger_overview ();
            });
            var cfg_btn = make_circle_toggle ("preferences-system-symbolic", "系统设置");
            cfg_btn.clicked.connect (() => {
                close ();
                backend.open_settings ();
            });
            bottom_row.pack_start (snip_btn, true, true, 0);
            bottom_row.pack_start (clip_btn, true, true, 0);
            bottom_row.pack_start (ov_btn, true, true, 0);
            bottom_row.pack_start (cfg_btn, true, true, 0);
            root_box.pack_start (bottom_row, false, false, 0);

            // === Compact Session Footer Bar (Lock / Logout / Shutdown) ===
            var footer = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 4);
            footer.homogeneous = true;
            footer.get_style_context ().add_class ("pcc-footer");
            var lock_btn = make_footer_btn ("system-lock-screen-symbolic", "锁屏");
            lock_btn.clicked.connect (() => { close (); backend.lock_screen (); });
            var logout_btn = make_footer_btn ("system-log-out-symbolic", "注销");
            logout_btn.clicked.connect (() => { close (); backend.logout_session (); });
            var pwr_btn = make_footer_btn ("system-shutdown-symbolic", "电源");
            pwr_btn.clicked.connect (() => { close (); backend.open_power_dialog (); });
            footer.pack_start (lock_btn, true, true, 0);
            footer.pack_start (logout_btn, true, true, 0);
            footer.pack_start (pwr_btn, true, true, 0);
            root_box.pack_start (footer, false, false, 0);

            root_box.show_all ();
            sync_ui ();
            return root_box;
        }

        private Gtk.Button make_pill_toggle (string icon_name, string title, string sub, out Gtk.Label sub_out) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-pill-btn");
            var row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 9);
            var well = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            well.get_style_context ().add_class ("pcc-icon-well");
            well.halign = Gtk.Align.CENTER;
            well.valign = Gtk.Align.CENTER;
            var img = new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.MENU);
            img.halign = Gtk.Align.CENTER;
            img.valign = Gtk.Align.CENTER;
            well.pack_start (img, true, true, 0);

            var txt = new Gtk.Box (Gtk.Orientation.VERTICAL, 1);
            txt.valign = Gtk.Align.CENTER;
            var t_lbl = new Gtk.Label (title);
            t_lbl.xalign = 0.0f;
            t_lbl.get_style_context ().add_class ("pcc-title");
            sub_out = new Gtk.Label (sub);
            sub_out.xalign = 0.0f;
            sub_out.ellipsize = Pango.EllipsizeMode.END;
            sub_out.max_width_chars = 9;
            sub_out.get_style_context ().add_class ("pcc-sub");
            txt.pack_start (t_lbl, false, false, 0);
            txt.pack_start (sub_out, false, false, 0);

            row.pack_start (well, false, false, 0);
            row.pack_start (txt, true, true, 0);
            btn.add (row);
            return btn;
        }

        private Gtk.Button make_circle_toggle (string icon_name, string tooltip) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-circle-btn");
            btn.tooltip_text = tooltip;
            var img = new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.LARGE_TOOLBAR);
            img.pixel_size = 20;
            btn.add (img);
            return btn;
        }

        private Gtk.Button make_mini_icon_btn (string icon_name, string tooltip) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-mini-btn");
            btn.tooltip_text = tooltip;
            btn.add (new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.MENU));
            return btn;
        }

        private Gtk.Button make_footer_btn (string icon_name, string label_txt) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-footer-btn");
            var row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 5);
            row.halign = Gtk.Align.CENTER;
            var img = new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.MENU);
            img.pixel_size = 14;
            var lbl = new Gtk.Label (label_txt);
            row.pack_start (img, false, false, 0);
            row.pack_start (lbl, false, false, 0);
            btn.add (row);
            return btn;
        }

        private void set_active_class (Gtk.Widget w, bool active) {
            var ctx = w.get_style_context ();
            if (active) {
                ctx.add_class ("pcc-active");
            } else {
                ctx.remove_class ("pcc-active");
            }
        }

        private void sync_ui () {
            if (root_box == null) {
                return;
            }
            syncing = true;

            bool effective_dark = backend.dark_mode;
            var gtk_settings = Gtk.Settings.get_default ();
            if (gtk_settings != null && gtk_settings.gtk_application_prefer_dark_theme) {
                effective_dark = true;
            }
            var rctx = root_box.get_style_context ();
            if (effective_dark) {
                rctx.add_class ("pcc-dark");
            } else {
                rctx.remove_class ("pcc-dark");
            }

            set_active_class (wifi_btn, backend.wifi_enabled);
            wifi_sub_lbl.label = backend.wifi_enabled
                ? (backend.wifi_ssid.length > 0 ? backend.wifi_ssid : "已开启")
                : "已关闭";

            set_active_class (bt_btn, backend.bt_enabled);
            set_active_class (caff_btn, backend.caffeine_active);
            set_active_class (dnd_btn, backend.dnd_enabled);
            dnd_sub_lbl.label = backend.dnd_enabled ? "已开启" : "已关闭";

            set_active_class (dark_btn, backend.dark_mode);
            set_active_class (night_btn, backend.night_light);

            if (backend.media.active) {
                media_title_lbl.label = backend.media.title.length > 0 ? backend.media.title : "正在播放";
                media_artist_lbl.label = backend.media.artist.length > 0 ? backend.media.artist : "媒体控制";
                media_play_icon.set_from_icon_name (
                    backend.media.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic",
                    Gtk.IconSize.MENU
                );
            } else {
                media_title_lbl.label = "暂无播放";
                media_artist_lbl.label = "媒体控制";
                media_play_icon.set_from_icon_name ("media-playback-start-symbolic", Gtk.IconSize.MENU);
            }

            brightness_card.visible = backend.has_brightness;
            if (backend.has_brightness) {
                brightness_scale.set_value (backend.brightness);
            }

            volume_scale.set_value (backend.muted ? 0.0 : backend.volume);
            if (backend.muted || backend.volume <= 0.01) {
                volume_icon.set_from_icon_name ("audio-volume-muted-symbolic", Gtk.IconSize.MENU);
            } else if (backend.volume < 0.35) {
                volume_icon.set_from_icon_name ("audio-volume-low-symbolic", Gtk.IconSize.MENU);
            } else if (backend.volume < 0.70) {
                volume_icon.set_from_icon_name ("audio-volume-medium-symbolic", Gtk.IconSize.MENU);
            } else {
                volume_icon.set_from_icon_name ("audio-volume-high-symbolic", Gtk.IconSize.MENU);
            }

            syncing = false;
        }

        public override void opened () {
            backend.refresh_all ();
        }

        public override void closed () {}
    }
}

public Wingpanel.Indicator? get_indicator (Module module, Wingpanel.IndicatorManager.ServerType server_type) {
    if (server_type != Wingpanel.IndicatorManager.ServerType.SESSION) {
        return null;
    }
    return new PantheonControlCenter.ControlCenterIndicator ();
}
