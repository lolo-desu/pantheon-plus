#!/usr/bin/env bash
# Sync current user's Pantheon theme, Wingpanel CSS, monitors.xml, and wallpaper
# into LightDM + lightdm-pantheon-greeter (pure Wayland).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TARGET_USER="${SUDO_USER:-$USER}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
TARGET_UID="$(id -u "$TARGET_USER")"
LIGHTDM_HOME="$(getent passwd lightdm | cut -d: -f6)"
LIGHTDM_HOME="${LIGHTDM_HOME:-/var/lib/lightdm}"

sudo install -d -m 755 /etc/lightdm/lightdm.conf.d
sudo install -Dm644 "$SCRIPT_DIR/50-pantheon-wayland.conf" \
    /etc/lightdm/lightdm.conf.d/50-pantheon-wayland.conf

sudo install -d -m 755 -o lightdm -g lightdm \
    "$LIGHTDM_HOME/.config" \
    "$LIGHTDM_HOME/.config/gtk-4.0" \
    "$LIGHTDM_HOME/.config/dconf"

if [[ -f "$TARGET_HOME/.config/monitors.xml" ]]; then
    sudo install -Dm644 -o lightdm -g lightdm "$TARGET_HOME/.config/monitors.xml" "$LIGHTDM_HOME/.config/monitors.xml"
    sudo install -Dm644 "$TARGET_HOME/.config/monitors.xml" /etc/xdg/monitors.xml
fi

if [[ -f "$TARGET_HOME/.config/gtk-4.0/gtk.css" ]]; then
    sudo install -Dm644 -o lightdm -g lightdm "$TARGET_HOME/.config/gtk-4.0/gtk.css" "$LIGHTDM_HOME/.config/gtk-4.0/gtk.css"
elif [[ -f "$REPO_ROOT/theme/gtk-4.0/gtk.css" ]]; then
    sudo install -Dm644 -o lightdm -g lightdm "$REPO_ROOT/theme/gtk-4.0/gtk.css" "$LIGHTDM_HOME/.config/gtk-4.0/gtk.css"
fi

# Mirror current user's wallpaper to a world-readable location for the greeter
WALLPAPER_URI="$(gsettings get org.gnome.desktop.background picture-uri 2>/dev/null | tr -d "'")"
WALLPAPER_PATH="${WALLPAPER_URI#file://}"
GREETER_WALLPAPER=""
if [[ -n "$WALLPAPER_PATH" && -f "$WALLPAPER_PATH" ]]; then
    EXT="${WALLPAPER_PATH##*.}"
    GREETER_WALLPAPER="/usr/share/backgrounds/${TARGET_USER}-wallpaper.${EXT}"
    sudo install -Dm644 "$WALLPAPER_PATH" "$GREETER_WALLPAPER"
    sudo busctl set-property org.freedesktop.Accounts \
        "/org/freedesktop/Accounts/User${TARGET_UID}" \
        org.freedesktop.DisplayManager.AccountsService BackgroundFile s \
        "$GREETER_WALLPAPER" 2>/dev/null || true
fi

sudo -u lightdm env HOME="$LIGHTDM_HOME" XDG_CONFIG_HOME="$LIGHTDM_HOME/.config" \
    TARGET_USER="$TARGET_USER" GREETER_WALLPAPER="$GREETER_WALLPAPER" \
    dbus-run-session -- bash -euo pipefail -c '
    gsettings set org.gnome.desktop.a11y.applications screen-magnifier-enabled false
    gsettings set org.gnome.desktop.interface scaling-factor 0
    gsettings set org.gnome.desktop.interface text-scaling-factor 0.97
    gsettings set org.gnome.desktop.interface font-name "IBM Plex Sans 10"
    gsettings set org.gnome.desktop.interface document-font-name "IBM Plex Sans 10"
    gsettings set org.gnome.desktop.interface monospace-font-name "Maple Mono NF CN 10"
    gsettings set org.gnome.desktop.interface gtk-theme "io.elementary.stylesheet.blueberry"
    gsettings set org.gnome.desktop.interface icon-theme "elementary"
    gsettings set org.gnome.desktop.interface cursor-theme "elementary"
    gsettings set org.gnome.desktop.interface cursor-size 24
    gsettings set org.gnome.desktop.interface color-scheme "prefer-dark"
    gsettings set org.gnome.desktop.interface clock-format "12h"
    gsettings set io.elementary.settings-daemon.prefers-color-scheme color-scheme "prefer-dark"
    gsettings set io.elementary.desktop.wingpanel use-transparency true
    gsettings set io.elementary.greeter last-user "$TARGET_USER"
    gsettings set io.elementary.greeter last-session-type "pantheon-wayland"
    if [[ -n "$GREETER_WALLPAPER" ]]; then
        gsettings set org.gnome.desktop.background picture-uri "file://${GREETER_WALLPAPER}"
        gsettings set org.gnome.desktop.background picture-uri-dark "file://${GREETER_WALLPAPER}"
        gsettings set org.gnome.desktop.background picture-options "zoom"
    fi
'

echo "Pantheon Greeter (LightDM Wayland) configuration synced for user: $TARGET_USER"
