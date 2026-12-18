#!/usr/bin/env bash
# Unified modular installer for pantheon-plus (Arch/CachyOS & Debian/Ubuntu)
set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BIN_DIR="${HOME}/.local/bin"
SYSTEMD_USER_DIR="${XDG_CONFIG_HOME}/systemd/user"

DO_THEME=0
DO_APPS=0
DO_PLUGINS=0
DO_PATCHES=0
DO_INPUT=0
DO_SETTINGS=0
DO_DEPS_ONLY=0
INSTALL_DEPS=0
DRY_RUN=0

usage() {
    cat <<EOF
pantheon-plus — Unified Pantheon 8 Enhancement Suite Installer (Arch/CachyOS & Debian/Ubuntu)

Usage: $(basename "$0") [OPTIONS]

Component flags (combine freely, or use --all):
  --all          Install everything (theme, apps, input, plugins, patches, settings)
  --theme        Install icons (elementary-pantheon-milo), GTK3/GTK4 CSS, and fontconfig
  --apps         Install pantheon-plus GUI, pantheon-launcher (daemon + trigger + systemd unit), pantheon-clip (daemon + UI + systemd unit), pantheon-snip, pantheon-pin, satty config
  --input        Install Fcitx5 configs, elementary-pantheon light/dark themes, and build ibusxwaylandscale addon
  --plugins      Build & install gala-rounded-corners, gala-kimpanel, gala-snip, gala-pop-shell, wingpanel-tray, wingpanel-control-center, wingpanel-datetime-zh
  --patches      Build & install patched Gala, Dock, Wingpanel, libwingpanel-interface, notifications, and portal-no-flash
  --settings     Apply Pantheon 8 gsettings (fonts, icon theme, Super overview, shortcuts, 5m idle-delay)

Utility flags:
  --deps-only    Install (or print in --dry-run) build & runtime dependencies for detected distro, then exit
  --with-deps    Also install distro build & runtime dependencies before running selected modules
  --dry-run      Print every action without modifying files, building, or running sudo commands
  -h, --help     Show this help message

Examples:
  ./install.sh --dry-run --all           # Preview full installation and distro/ABI detection
  ./install.sh --deps-only               # Install required apt/pacman build & runtime packages
  ./install.sh --theme --apps --settings # Fast user-level setup (no sudo required)
  ./install.sh --plugins --patches       # Build & install all native Gala/Wingpanel plugins & patches
EOF
}

if [[ $# -eq 0 ]]; then
    usage
    exit 0
fi

while [[ $# -gt 0 ]]; do
    case "$1" in
        --all)
            DO_THEME=1
            DO_APPS=1
            DO_INPUT=1
            DO_PLUGINS=1
            DO_PATCHES=1
            DO_SETTINGS=1
            ;;
        --theme)      DO_THEME=1 ;;
        --apps)       DO_APPS=1 ;;
        --input)      DO_INPUT=1 ;;
        --plugins)    DO_PLUGINS=1 ;;
        --patches)    DO_PATCHES=1 ;;
        --settings)   DO_SETTINGS=1 ;;
        --deps-only)  DO_DEPS_ONLY=1 ;;
        --with-deps)  INSTALL_DEPS=1 ;;
        --dry-run)    DRY_RUN=1 ;;
        -h|--help)    usage; exit 0 ;;
        *)
            echo "Error: unknown option '$1'" >&2
            echo "Run '$(basename "$0") --help' for usage." >&2
            exit 2
            ;;
    esac
    shift
done

run() {
    if [[ "$DRY_RUN" -eq 1 ]]; then
        printf '[dry-run]'
        printf ' %q' "$@"
        printf '\n'
    else
        "$@"
    fi
}

gtk4_atleast() {
    local req="$1"
    if command -v pkg-config >/dev/null 2>&1 && pkg-config --exists gtk4 2>/dev/null; then
        pkg-config --atleast-version="$req" gtk4 2>/dev/null
        return $?
    fi
    local gtk4_ver=""
    gtk4_ver="$(detect_installed_pkg_version gtk4 libgtk-4-1 2>/dev/null || true)"
    if [[ -n "$gtk4_ver" ]] && printf '%s\n%s\n' "$req" "$gtk4_ver" | sort -V -C 2>/dev/null; then
        return 0
    fi
    return 1
}

gtk4_needs_spinner_fix() {
    gtk4_atleast 4.24
}

gtk4_supports_css_root() {
    gtk4_atleast 4.16
}

has_systemd_user() {
    command -v systemctl >/dev/null 2>&1 \
        && [[ -d /run/systemd/system ]] \
        && systemctl --user show-environment >/dev/null 2>&1
}

install_deps() {
    echo "==> Dependencies for ${DISTRO_PRETTY} (family=${DISTRO_FAMILY}):"
    if [[ "$DISTRO_FAMILY" == "debian" ]]; then
        local deb_pkgs=(
            git meson ninja-build valac build-essential pkg-config patch
            libgtk-4-dev libgranite-7-dev libwingpanel-dev libgala-dev
            libgee-0.8-dev libjson-glib-dev libcairo2-dev libpango1.0-dev libgdk-pixbuf-2.0-dev
            libpulse-dev libnm-dev
            libfcitx5core-dev libfcitx5utils-dev libxcb1-dev libxcb-randr0-dev
            libwayland-dev wayland-protocols
            python3 python3-gi python3-cairo python3-pil python3-xlib
            gir1.2-gtk-4.0 gir1.2-adw-1 gir1.2-pango-1.0
            wl-clipboard xclip libnotify-bin
            fcitx5 fcitx5-rime
        )
        echo "  Core packages: ${deb_pkgs[*]}"
        echo "  Optional (install if in your repo): satty fonts-ibm-plex fonts-noto-cjk fonts-noto-color-emoji"
        echo "  Pop!_OS Launcher backend: pop-launcher (not in standard Debian repos — build from https://github.com/pop-os/launcher with cargo/just or install from Pop!_OS APT repo)"
        run sudo apt-get update
        run sudo apt-get install -y "${deb_pkgs[@]}"
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo "[dry-run] optional: sudo apt-get install -y satty (if available in Debian repo/backports)"
        elif apt-cache show satty >/dev/null 2>&1; then
            sudo apt-get install -y satty || true
        fi
    elif [[ "$DISTRO_FAMILY" == "arch" ]]; then
        local arch_pkgs=(
            git meson ninja vala base-devel pkgconf patch
            gtk4 granite7 wingpanel gala libgee json-glib cairo pango gdk-pixbuf2
            pop-launcher
            fcitx5 fcitx5-rime libxcb wayland wayland-protocols
            python python-gobject python-cairo python-pillow python-xlib
            wl-clipboard xclip libnotify satty
            ttf-ibm-plex ttf-ibm-plex-sans-sc ttf-ibmplex-mono-nerd noto-fonts-cjk noto-fonts-emoji
        )
        echo "  Packages: ${arch_pkgs[*]}"
        echo "  Pop!_OS Launcher backend: pop-launcher (installed via pacman -S pop-launcher)"
        run sudo pacman -S --needed "${arch_pkgs[@]}"
    else
        echo "Warning: unsupported distro family '${DISTRO_FAMILY}'. Install build & runtime deps manually." >&2
    fi
}

install_theme() {
    echo "==> [theme] Installing elementary-pantheon-milo icon theme, GTK CSS, and fontconfig..."
    local icon_dst="${XDG_DATA_HOME}/icons/elementary-pantheon-milo"
    run mkdir -p "${XDG_DATA_HOME}/icons" "${XDG_CONFIG_HOME}/gtk-3.0" "${XDG_CONFIG_HOME}/gtk-4.0" "${XDG_CONFIG_HOME}/fontconfig"
    run rm -rf "$icon_dst"
    run cp -a "${REPO_ROOT}/theme/icons/elementary-pantheon-milo" "$icon_dst"
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        run gtk-update-icon-cache -f -t "$icon_dst"
    fi

    # Patch WeChat desktop entry if present so it resolves Icon=wechat from our icon theme
    local wechat_sys="/usr/share/applications/wechat.desktop"
    local wechat_user="${XDG_DATA_HOME}/applications/wechat.desktop"
    if [[ -f "$wechat_user" || -f "$wechat_sys" ]]; then
        run mkdir -p "${XDG_DATA_HOME}/applications"
        if [[ ! -f "$wechat_user" ]]; then
            run cp "$wechat_sys" "$wechat_user"
        fi
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo "[dry-run] patch Icon=wechat in ${wechat_user}"
        else
            if grep -q '^Icon=' "$wechat_user"; then
                sed -i 's|^Icon=.*|Icon=wechat|' "$wechat_user"
            else
                printf '\nIcon=wechat\n' >> "$wechat_user"
            fi
            command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "${XDG_DATA_HOME}/applications" || true
        fi
    fi

    run install -Dm644 "${REPO_ROOT}/theme/gtk-3.0/gtk.css" "${XDG_CONFIG_HOME}/gtk-3.0/gtk.css"
    local gtk4_dst="${XDG_CONFIG_HOME}/gtk-4.0/gtk.css"
    local gtk4_fix_src="${REPO_ROOT}/theme/gtk-4.0/gtk424-spinner-fix.css"
    local gtk4_fix_dst="${XDG_CONFIG_HOME}/gtk-4.0/gtk424-spinner-fix.css"
    if gtk4_needs_spinner_fix && [[ -f "$gtk4_fix_src" ]]; then
        echo "  GTK >= 4.24 detected: applying gtk424-spinner-fix.css workaround"
        run install -Dm644 "$gtk4_fix_src" "$gtk4_fix_dst"
        if [[ "$DRY_RUN" -eq 1 ]]; then
            echo "[dry-run] compose ${gtk4_dst} from theme/gtk-4.0/gtk.css + theme/gtk-4.0/gtk424-spinner-fix.css"
        else
            {
                cat "${REPO_ROOT}/theme/gtk-4.0/gtk.css"
                printf '\n'
                cat "$gtk4_fix_src"
            } > "${gtk4_dst}.tmp"
            mv -f "${gtk4_dst}.tmp" "$gtk4_dst"
        fi
    else
        echo "  GTK < 4.24 (or not detected): installing base gtk.css without GTK 4.24 spinner workaround"
        if gtk4_supports_css_root; then
            run install -Dm644 "${REPO_ROOT}/theme/gtk-4.0/gtk.css" "$gtk4_dst"
        elif [[ "$DRY_RUN" -eq 1 ]]; then
            echo "[dry-run] install ${REPO_ROOT}/theme/gtk-4.0/gtk.css -> ${gtk4_dst} (stripping GTK 4.16+ :root rule)"
        else
            echo "  GTK < 4.16 detected: stripping CSS :root rule for compatibility"
            sed '/^:root[[:space:]]*{/,/^}/d' "${REPO_ROOT}/theme/gtk-4.0/gtk.css" > "${gtk4_dst}.tmp"
            install -Dm644 "${gtk4_dst}.tmp" "$gtk4_dst"
            rm -f "${gtk4_dst}.tmp"
        fi
        if [[ -f "$gtk4_fix_dst" ]]; then
            run rm -f "$gtk4_fix_dst"
        fi
    fi
    run install -Dm644 "${REPO_ROOT}/theme/fontconfig/fonts.conf" "${XDG_CONFIG_HOME}/fontconfig/fonts.conf"
    if command -v fc-cache >/dev/null 2>&1; then
        run fc-cache -fv
    fi
}

build_meson_target() {
    local section="$1"
    local name="$2"
    local src_dir="$3"
    local prefix="$4"
    local libdir="$5"
    echo "==> [${section}] Building & installing ${name} (prefix=${prefix}, libdir=${libdir})..."
    if [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] meson setup /tmp/pantheon-plus-${name}-build ${src_dir} --prefix=${prefix} --libdir=${libdir} --buildtype=release"
        echo "[dry-run] ninja -C /tmp/pantheon-plus-${name}-build && sudo ninja -C /tmp/pantheon-plus-${name}-build install"
        return 0
    fi
    local bdir
    bdir="$(mktemp -d -t "pantheon-plus-${name}.XXXXXX")"
    trap 'rm -rf "$bdir"' RETURN
    meson setup "$bdir" "$src_dir" --prefix="$prefix" --libdir="$libdir" --buildtype=release
    ninja -C "$bdir"
    sudo ninja -C "$bdir" install
}

build_meson_plugin() {
    build_meson_target "plugins" "$@"
}

install_apps() {
    echo "==> [apps] Installing pantheon-plus GUI, pantheon-launcher, pantheon-clip, pantheon-snip, pantheon-pin, and Satty config..."
    run mkdir -p "$BIN_DIR" "$SYSTEMD_USER_DIR" "${XDG_CONFIG_HOME}/satty" "${XDG_DATA_HOME}/applications" "${XDG_DATA_HOME}/icons/hicolor/scalable/apps"
    run install -m 755 "${REPO_ROOT}/apps/pantheon-plus-gui/pantheon-plus" "${BIN_DIR}/pantheon-plus"
    run install -m 755 "${REPO_ROOT}/apps/pantheon-plus-gui/pantheon-caffeine" "${BIN_DIR}/pantheon-caffeine"
    run install -m 644 "${REPO_ROOT}/apps/pantheon-plus-gui/pantheon-plus.desktop" "${XDG_DATA_HOME}/applications/pantheon-plus.desktop"
    run install -m 644 "${REPO_ROOT}/theme/icons/elementary-pantheon-milo/apps/scalable/pantheon-plus.svg" "${XDG_DATA_HOME}/icons/hicolor/scalable/apps/pantheon-plus.svg"
    run install -m 755 "${REPO_ROOT}/apps/pantheon-clip/pantheon-clip-daemon" "${BIN_DIR}/pantheon-clip-daemon"
    run install -m 755 "${REPO_ROOT}/apps/pantheon-clip/pantheon-clip-ui" "${BIN_DIR}/pantheon-clip-ui"
    run install -m 755 "${REPO_ROOT}/apps/pantheon-snip/pantheon-snip" "${BIN_DIR}/pantheon-snip"
    run install -m 755 "${REPO_ROOT}/apps/pantheon-snip/pantheon-pin" "${BIN_DIR}/pantheon-pin"
    run install -m 644 "${REPO_ROOT}/apps/pantheon-clip/pantheon-clip.service" "${SYSTEMD_USER_DIR}/pantheon-clip.service"
    run install -m 644 "${REPO_ROOT}/apps/pantheon-snip/satty/config.toml" "${XDG_CONFIG_HOME}/satty/config.toml"

    # Build & install native elementary OS 8 System Settings (Switchboard 3) plug when available
    if [[ -d "${REPO_ROOT}/apps/switchboard-plug-pantheon-plus" ]]; then
        if pkg-config --exists switchboard-3 2>/dev/null; then
            build_meson_target "apps" "switchboard-plug-pantheon-plus" "${REPO_ROOT}/apps/switchboard-plug-pantheon-plus" "/usr" "${MESON_LIBDIR}"
        else
            echo "Note: switchboard-3 dev package not found; skipping native System Settings plug (standalone pantheon-plus GUI still installed)." >&2
        fi
    fi

    # Build & install Pop!_OS-style Pantheon Launcher (/usr/local/bin/pantheon-launcher & pantheon-launcher-trigger)
    if [[ ! -x "$(command -v pop-launcher 2>/dev/null || true)" ]]; then
        echo "Warning: 'pop-launcher' backend not found in PATH. Install via 'sudo pacman -S pop-launcher' (Arch/CachyOS) or build from https://github.com/pop-os/launcher (Debian/Ubuntu)." >&2
    fi
    build_meson_target "apps" "pantheon-launcher" "${REPO_ROOT}/apps/pantheon-launcher" "/usr/local" "lib"
    local launcher_unit_src=""
    for cand in \
        "${REPO_ROOT}/apps/pantheon-launcher/pantheon-launcher.service" \
        "${REPO_ROOT}/apps/pantheon-launcher/data/pantheon-launcher.service"; do
        if [[ -f "$cand" ]]; then
            launcher_unit_src="$cand"
            break
        fi
    done
    if [[ -n "$launcher_unit_src" ]]; then
        run install -m 644 "$launcher_unit_src" "${SYSTEMD_USER_DIR}/pantheon-launcher.service"
    elif [[ "$DRY_RUN" -eq 1 ]]; then
        echo "[dry-run] install -m 644 ${REPO_ROOT}/apps/pantheon-launcher/data/pantheon-launcher.service ${SYSTEMD_USER_DIR}/pantheon-launcher.service"
    fi

    if command -v update-desktop-database >/dev/null 2>&1; then
        run update-desktop-database "${XDG_DATA_HOME}/applications" || true
    fi

    if [[ "$DRY_RUN" -eq 1 ]]; then
        if has_systemd_user; then
            run systemctl --user daemon-reload
            run systemctl --user enable --now pantheon-clip.service
            run systemctl --user restart pantheon-clip.service
            run systemctl --user enable --now pantheon-launcher.service
            run systemctl --user restart pantheon-launcher.service
        else
            echo "[dry-run] skipping systemctl --user (no active systemd user session detected)"
        fi
    elif has_systemd_user; then
        run systemctl --user daemon-reload
        run systemctl --user enable --now pantheon-clip.service
        run systemctl --user restart pantheon-clip.service
        run systemctl --user enable --now pantheon-launcher.service
        run systemctl --user restart pantheon-launcher.service
    else
        echo "Note: systemd --user session not active; unit files installed to ${SYSTEMD_USER_DIR} without starting services." >&2
    fi
}

install_input() {
    echo "==> [input] Installing Fcitx5 configs, elementary-pantheon light/dark themes, and ibusxwaylandscale addon..."
    run mkdir -p "${XDG_CONFIG_HOME}/fcitx5/conf" "${XDG_DATA_HOME}/fcitx5/themes"
    run install -Dm644 "${REPO_ROOT}/input/fcitx5-config/classicui.conf" "${XDG_CONFIG_HOME}/fcitx5/conf/classicui.conf"
    run install -Dm644 "${REPO_ROOT}/input/fcitx5-config/quickphrase.conf" "${XDG_CONFIG_HOME}/fcitx5/conf/quickphrase.conf"
    for theme_dir in elementary-pantheon elementary-pantheon-dark; do
        run rm -rf "${XDG_DATA_HOME}/fcitx5/themes/${theme_dir}"
        run cp -a "${REPO_ROOT}/input/fcitx5-themes/${theme_dir}" "${XDG_DATA_HOME}/fcitx5/themes/${theme_dir}"
    done
    run "${REPO_ROOT}/input/fcitx5-xwayland-scale/build-fcitx5-xwayland-scale.sh"
}

install_plugins() {
    echo "==> [plugins] Building & installing Gala and Wingpanel native plugins..."
    # Gala plugins install to /usr/local/lib/gala/plugins (loaded ahead of system plugins by patched Gala)
    build_meson_plugin "gala-rounded-corners" "${REPO_ROOT}/plugins/gala-rounded-corners" "/usr/local" "lib"
    build_meson_plugin "gala-kimpanel" "${REPO_ROOT}/plugins/gala-kimpanel" "/usr/local" "lib"
    build_meson_plugin "gala-snip" "${REPO_ROOT}/plugins/gala-snip" "/usr/local" "lib"
    build_meson_plugin "gala-pop-shell" "${REPO_ROOT}/plugins/gala-pop-shell" "/usr/local" "lib"
    # Wingpanel tray & macOS-style semi-skeuomorphic Control Center install dynamically to pkg-config indicatorsdir
    build_meson_plugin "wingpanel-tray" "${REPO_ROOT}/plugins/wingpanel-tray" "/usr" "${MESON_LIBDIR}"
    build_meson_plugin "wingpanel-control-center" "${REPO_ROOT}/plugins/wingpanel-control-center" "/usr" "${MESON_LIBDIR}"
    # Natural Simplified Chinese datetime indicator (pacman hook on Arch, dpkg-divert on Debian)
    run "${REPO_ROOT}/plugins/wingpanel-datetime-zh/build-and-install.sh"
}

install_patches() {
    echo "==> [patches] Building & installing patched Gala, Dock, Wingpanel, Notifications, and Portal..."
    run "${REPO_ROOT}/patches/gala/build-gala-patched.sh"
    run "${REPO_ROOT}/patches/dock/build-dock-patched.sh"
    run "${REPO_ROOT}/patches/wingpanel/build-wingpanel-patched.sh"
    run "${REPO_ROOT}/patches/wingpanel/build-wingpanel-interface-patched.sh"
    run "${REPO_ROOT}/patches/wingpanel-sound/build-and-install.sh"
    run "${REPO_ROOT}/patches/notifications/build-pantheon-notifications.sh"
    run "${REPO_ROOT}/patches/portal-no-flash/build-no-flash-portal.sh"
}

apply_settings() {
    echo "==> [settings] Applying Pantheon 8 gsettings..."
    run "${REPO_ROOT}/theme/apply-pantheon-settings.sh"
}

echo "================================================================"
echo " pantheon-plus installer"
echo "================================================================"
print_distro_summary
[[ "$DRY_RUN" -eq 1 ]] && echo "Mode:                   DRY-RUN (no system/file changes)"
echo "================================================================"

if [[ "$DO_DEPS_ONLY" -eq 1 ]]; then
    install_deps
    exit 0
fi

if [[ "$INSTALL_DEPS" -eq 1 ]]; then
    install_deps
fi

[[ "$DO_THEME" -eq 1 ]]    && install_theme
[[ "$DO_APPS" -eq 1 ]]     && install_apps
[[ "$DO_INPUT" -eq 1 ]]    && install_input
[[ "$DO_PLUGINS" -eq 1 ]]  && install_plugins
[[ "$DO_PATCHES" -eq 1 ]]  && install_patches
[[ "$DO_SETTINGS" -eq 1 ]] && apply_settings

echo
echo "==> pantheon-plus finished!"
if [[ "$DO_PLUGINS" -eq 1 || "$DO_PATCHES" -eq 1 ]]; then
    echo "NOTE: Gala was not restarted to protect your live Wayland/X11 session. Re-login or reboot to activate Gala binary & plugin changes."
fi
