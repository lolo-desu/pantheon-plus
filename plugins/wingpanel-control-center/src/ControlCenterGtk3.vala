/*
 * Pantheon Plus Semi-Skeuomorphic macOS-Layout Control Center (GTK3 / Wingpanel 8.0.x)
 * SPDX-License-Identifier: MIT
 */

namespace PantheonControlCenter {

    private const string CC_CSS_GTK3 = """
.pcc-root {
    padding: 12px;
}

.pcc-card {
    border-radius: 13px;
    border: 1px solid rgba(0, 0, 0, 0.16);
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.92), rgba(244, 244, 247, 0.88));
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.90),
        0 1px 2px rgba(0, 0, 0, 0.08),
        0 2px 6px rgba(0, 0, 0, 0.05);
    padding: 10px 12px;
}

.pcc-root.pcc-dark .pcc-card {
    border: 1px solid rgba(0, 0, 0, 0.58);
    background-image: linear-gradient(to bottom, rgba(56, 56, 60, 0.92), rgba(44, 44, 48, 0.90));
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.11),
        0 1px 3px rgba(0, 0, 0, 0.28);
}

button.pcc-pill-btn {
    border-radius: 13px;
    border: 1px solid rgba(0, 0, 0, 0.16);
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.92), rgba(242, 243, 246, 0.88));
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.90),
        0 1px 2px rgba(0, 0, 0, 0.08);
    padding: 8px 10px;
    color: #1c1c1e;
    transition: all 140ms ease;
}

.pcc-root.pcc-dark button.pcc-pill-btn {
    border: 1px solid rgba(0, 0, 0, 0.58);
    background-image: linear-gradient(to bottom, rgba(56, 56, 60, 0.92), rgba(44, 44, 48, 0.90));
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.11),
        0 1px 3px rgba(0, 0, 0, 0.28);
    color: #f2f2f7;
}

button.pcc-pill-btn:hover {
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.98), rgba(248, 248, 250, 0.94));
}

.pcc-root.pcc-dark button.pcc-pill-btn:hover {
    background-image: linear-gradient(to bottom, rgba(66, 66, 72, 0.95), rgba(52, 52, 58, 0.92));
}

.pcc-icon-well {
    min-width: 32px;
    min-height: 32px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.14);
    background-image: linear-gradient(to bottom, rgba(0, 0, 0, 0.06), rgba(0, 0, 0, 0.02));
    box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.08);
    color: #3a3a3c;
}

.pcc-root.pcc-dark .pcc-icon-well {
    border: 1px solid rgba(255, 255, 255, 0.10);
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.10), rgba(255, 255, 255, 0.05));
    color: #e5e5ea;
}

.pcc-active .pcc-icon-well,
button.pcc-circle-btn.pcc-active {
    border: 1px solid rgba(13, 82, 191, 0.58);
    background-image: linear-gradient(to bottom, #54a5f8, #3689e6);
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.42),
        0 1px 3px rgba(54, 137, 230, 0.36);
    color: #ffffff;
}

button.pcc-circle-btn {
    min-width: 56px;
    min-height: 56px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.16);
    background-image: linear-gradient(to bottom, rgba(255, 255, 255, 0.92), rgba(240, 241, 245, 0.88));
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.88),
        0 1px 2px rgba(0, 0, 0, 0.09);
    color: #1c1c1e;
    padding: 0;
}

.pcc-dim-icon {
    opacity: 0.55;
}

.pcc-root.pcc-dark button.pcc-circle-btn {
    border: 1px solid rgba(0, 0, 0, 0.58);
    background-image: linear-gradient(to bottom, rgba(58, 58, 63, 0.92), rgba(45, 45, 50, 0.90));
    box-shadow:
        inset 0 1px 0 0 rgba(255, 255, 255, 0.12),
        0 1px 3px rgba(0, 0, 0, 0.28);
    color: #f2f2f7;
}

button.pcc-mini-btn {
    border-radius: 999px;
    border: 1px solid transparent;
    background: transparent;
    padding: 4px 6px;
    min-width: 28px;
    min-height: 28px;
}

button.pcc-mini-btn:hover {
    background-color: rgba(0, 0, 0, 0.07);
}

.pcc-root.pcc-dark button.pcc-mini-btn:hover {
    background-color: rgba(255, 255, 255, 0.10);
}

.pcc-title {
    font-weight: 600;
    font-size: 12.5px;
}

.pcc-sub {
    font-size: 11px;
    opacity: 0.68;
}

.pcc-section-hdr {
    font-weight: 600;
    font-size: 11.5px;
    opacity: 0.82;
    margin-bottom: 4px;
}

.pcc-scale trough {
    min-height: 18px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.16);
    background-image: linear-gradient(to bottom, rgba(0, 0, 0, 0.11), rgba(0, 0, 0, 0.05));
    box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.12);
}

.pcc-root.pcc-dark .pcc-scale trough {
    border: 1px solid rgba(0, 0, 0, 0.55);
    background-image: linear-gradient(to bottom, rgba(16, 16, 18, 0.72), rgba(26, 26, 30, 0.62));
}

.pcc-scale highlight {
    border-radius: 999px;
    border: none;
    background-image: linear-gradient(to bottom, #54a5f8, #3689e6);
    box-shadow: inset 0 1px 0 0 rgba(255, 255, 255, 0.35);
}

.pcc-scale slider {
    min-width: 18px;
    min-height: 18px;
    border-radius: 999px;
    border: 1px solid rgba(0, 0, 0, 0.22);
    background-image: linear-gradient(to bottom, #ffffff, #eceef2);
    box-shadow:
        inset 0 1px 0 0 #ffffff,
        0 1px 3px rgba(0, 0, 0, 0.26);
    margin: -1px;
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
            Object (code_name: "pantheon-control-center");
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
            backend.config_changed.connect (() => {
                visible = backend.control_center_enabled;
            });
            backend.state_updated.connect (sync_ui);
        }

        public override Gtk.Widget get_display_widget () {
            return panel_icon;
        }

        public override Gtk.Widget? get_widget () {
            if (root_box != null) {
                return root_box;
            }

            root_box = new Gtk.Box (Gtk.Orientation.VERTICAL, 10);
            root_box.get_style_context ().add_class ("pcc-root");
            root_box.width_request = 324;

            // === Top 2-column macOS grid ===
            var top_grid = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 10);
            top_grid.homogeneous = true;

            // Left column: Wi-Fi pill + [BT | Caffeine] circles + Focus pill
            var left_col = new Gtk.Box (Gtk.Orientation.VERTICAL, 10);

            wifi_btn = make_pill_toggle ("network-wireless-symbolic", "Wi-Fi", "未连接", out wifi_sub_lbl);
            wifi_btn.clicked.connect (() => backend.toggle_wifi ());
            left_col.pack_start (wifi_btn, false, false, 0);

            var circle_row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 16);
            circle_row.halign = Gtk.Align.CENTER;
            bt_btn = make_circle_toggle ("bluetooth-active-symbolic", "蓝牙");
            bt_btn.clicked.connect (() => backend.toggle_bluetooth ());
            caff_btn = make_circle_toggle ("pantheon-caffeine-symbolic", "咖啡因防休眠");
            caff_btn.clicked.connect (() => backend.toggle_caffeine ());
            circle_row.pack_start (bt_btn, false, false, 0);
            circle_row.pack_start (caff_btn, false, false, 0);
            left_col.pack_start (circle_row, false, false, 0);

            dnd_btn = make_pill_toggle ("notification-disabled-symbolic", "勿扰专注", "已关闭", out dnd_sub_lbl);
            dnd_btn.clicked.connect (() => backend.toggle_dnd ());
            left_col.pack_start (dnd_btn, false, false, 0);

            // Right column: Media card + [Dark Mode | Night Light] circles
            var right_col = new Gtk.Box (Gtk.Orientation.VERTICAL, 10);

            var media_card = new Gtk.Box (Gtk.Orientation.VERTICAL, 6);
            media_card.get_style_context ().add_class ("pcc-card");
            media_card.vexpand = true;

            var media_top = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 8);
            var media_art = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            media_art.get_style_context ().add_class ("pcc-icon-well");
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
            media_title_lbl.max_width_chars = 12;
            media_title_lbl.get_style_context ().add_class ("pcc-title");
            media_artist_lbl = new Gtk.Label ("媒体控制");
            media_artist_lbl.xalign = 0.0f;
            media_artist_lbl.ellipsize = Pango.EllipsizeMode.END;
            media_artist_lbl.max_width_chars = 13;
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

            right_col.pack_start (media_card, true, true, 0);

            var right_circles = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 16);
            right_circles.halign = Gtk.Align.CENTER;
            dark_btn = make_circle_toggle ("weather-clear-night-symbolic", "深色外观");
            dark_btn.clicked.connect (() => backend.toggle_dark_mode ());
            night_btn = make_circle_toggle ("night-light-symbolic", "护眼夜间模式");
            night_btn.clicked.connect (() => backend.toggle_night_light ());
            right_circles.pack_start (dark_btn, false, false, 0);
            right_circles.pack_start (night_btn, false, false, 0);
            right_col.pack_start (right_circles, false, false, 0);

            top_grid.pack_start (left_col, true, true, 0);
            top_grid.pack_start (right_col, true, true, 0);
            root_box.pack_start (top_grid, false, false, 0);

            // === Brightness slider capsule ===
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

            // === Sound volume slider capsule ===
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

            // === Bottom 4 circular utility buttons ===
            var bottom_row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 18);
            bottom_row.halign = Gtk.Align.CENTER;
            var snip_btn = make_circle_toggle ("applets-screenshooter-symbolic", "冻结截屏 (Win+Shift+S)");
            snip_btn.clicked.connect (() => {
                close ();
                Timeout.add (120, () => { backend.trigger_screenshot (); return Source.REMOVE; });
            });
            var clip_btn = make_circle_toggle ("edit-paste-symbolic", "剪贴板历史");
            clip_btn.clicked.connect (() => {
                close ();
                backend.trigger_clipboard ();
            });
            var ov_btn = make_circle_toggle ("view-grid-symbolic", "多任务视图");
            ov_btn.clicked.connect (() => {
                close ();
                backend.trigger_overview ();
            });
            var cfg_btn = make_circle_toggle ("preferences-system-symbolic", "Pantheon Plus 设置");
            cfg_btn.clicked.connect (() => {
                close ();
                backend.open_settings ();
            });
            bottom_row.pack_start (snip_btn, false, false, 0);
            bottom_row.pack_start (clip_btn, false, false, 0);
            bottom_row.pack_start (ov_btn, false, false, 0);
            bottom_row.pack_start (cfg_btn, false, false, 0);
            root_box.pack_start (bottom_row, false, false, 0);

            root_box.show_all ();
            sync_ui ();
            return root_box;
        }

        private Gtk.Button make_pill_toggle (string icon_name, string title, string subtitle, out Gtk.Label sub_lbl) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-pill-btn");
            var row = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 8);
            var well = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            well.get_style_context ().add_class ("pcc-icon-well");
            well.valign = Gtk.Align.CENTER;
            var img = new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.MENU);
            img.halign = Gtk.Align.CENTER;
            img.valign = Gtk.Align.CENTER;
            well.pack_start (img, true, true, 0);

            var col = new Gtk.Box (Gtk.Orientation.VERTICAL, 0);
            col.valign = Gtk.Align.CENTER;
            var t_lbl = new Gtk.Label (title);
            t_lbl.xalign = 0.0f;
            t_lbl.get_style_context ().add_class ("pcc-title");
            sub_lbl = new Gtk.Label (subtitle);
            sub_lbl.xalign = 0.0f;
            sub_lbl.ellipsize = Pango.EllipsizeMode.END;
            sub_lbl.max_width_chars = 10;
            sub_lbl.get_style_context ().add_class ("pcc-sub");
            col.pack_start (t_lbl, false, false, 0);
            col.pack_start (sub_lbl, false, false, 0);

            row.pack_start (well, false, false, 0);
            row.pack_start (col, true, true, 0);
            btn.add (row);
            return btn;
        }

        private Gtk.Button make_circle_toggle (string icon_name, string tooltip) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-circle-btn");
            btn.tooltip_text = tooltip;
            var img = new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.MENU);
            img.pixel_size = 18;
            btn.add (img);
            return btn;
        }

        private Gtk.Button make_mini_icon_btn (string icon_name, string tooltip) {
            var btn = new Gtk.Button ();
            btn.get_style_context ().add_class ("pcc-mini-btn");
            btn.tooltip_text = tooltip;
            var img = new Gtk.Image.from_icon_name (icon_name, Gtk.IconSize.MENU);
            btn.add (img);
            return btn;
        }

        private static void set_active_class (Gtk.Widget w, bool active) {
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
            var rctx = root_box.get_style_context ();
            if (backend.dark_mode) {
                rctx.add_class ("pcc-dark");
            } else {
                rctx.remove_class ("pcc-dark");
            }

            set_active_class (wifi_btn, backend.wifi_enabled);
            wifi_sub_lbl.label = backend.wifi_ssid;

            set_active_class (bt_btn, backend.bt_enabled);
            set_active_class (caff_btn, backend.caffeine_active);
            set_active_class (dnd_btn, backend.dnd_enabled);
            dnd_sub_lbl.label = backend.dnd_enabled ? "已开启" : "已关闭";
            set_active_class (dark_btn, backend.dark_mode);
            set_active_class (night_btn, backend.night_light);

            media_title_lbl.label = backend.media.title;
            media_artist_lbl.label = backend.media.artist.length > 0 ? backend.media.artist : (backend.media.active ? "媒体" : "媒体控制");
            media_play_icon.icon_name = backend.media.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic";

            brightness_card.visible = backend.has_brightness;
            brightness_scale.set_value (backend.brightness);

            volume_scale.set_value (backend.volume);
            if (backend.muted || backend.volume <= 0.01) {
                volume_icon.icon_name = "audio-volume-muted-symbolic";
            } else if (backend.volume < 0.35) {
                volume_icon.icon_name = "audio-volume-low-symbolic";
            } else if (backend.volume < 0.70) {
                volume_icon.icon_name = "audio-volume-medium-symbolic";
            } else {
                volume_icon.icon_name = "audio-volume-high-symbolic";
            }

            syncing = false;
        }

        public override void opened () {
            backend.refresh_all ();
        }

        public override void closed () {
        }
    }
}

public Wingpanel.Indicator? get_indicator (Module module, Wingpanel.IndicatorManager.ServerType server_type) {
    if (server_type != Wingpanel.IndicatorManager.ServerType.SESSION) {
        return null;
    }
    return new PantheonControlCenter.ControlCenterIndicator ();
}
