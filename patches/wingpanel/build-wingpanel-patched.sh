#!/usr/bin/env bash
set -euo pipefail

# Build and install patched io.elementary.wingpanel into /usr/local/bin/io.elementary.wingpanel
# Distro-agnostic: supports BOTH Arch/CachyOS (Mutter 51+) and Debian/Ubuntu (Mutter 14-18).
#
# Included Pantheon 8 fixes:
#   - Follow org.gnome.desktop.interface icon-theme (with live reload and "elementary" fallback)
#     so the Applications Menu (libslingshot.so) and Wingpanel indicators use custom icon themes
#   - Wayland popover focus & Super+Space reliability fix (prevents :backdrop grayed icons
#     and silent xdg_popup.grab dismissal)
#   - Seamless popover arrow fusion (removes top inset highlight seam & corner collision)
#     and smooth continuous hover-switch/open/close popover animations
#     (hot-toggleable via ~/.config/pantheon-plus/settings.conf: wingpanel_popover_animation=true)
#   - Monitor hotplug / virtual-display switch width resilience (prevents null Gdk.Monitor
#     resetting PanelWindow width_request to 0 and collapsing/centering the top bar, and
#     re-syncs width on enter-monitor / monitor geometry & scale changes)
#
# Installed to /usr/local/bin/io.elementary.wingpanel (ahead of /usr/bin in Gala's PATH), so it
# survives package upgrades without touching system /usr/bin/io.elementary.wingpanel.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

PATCH_ICON_THEME="${SCRIPT_DIR}/wingpanel-respect-icon-theme.patch"
PATCH_POPOVER_FOCUS="${SCRIPT_DIR}/wingpanel-wayland-popover-focus.patch"
PATCH_POPOVER_ANIMATION="${SCRIPT_DIR}/wingpanel-popover-animation-and-arrow.patch"
PATCH_MONITOR_WIDTH="${SCRIPT_DIR}/wingpanel-monitor-hotplug-width-fix.patch"

TAG="${UPSTREAM_TAG:-${WINGPANEL_TAG:-}}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version)
            TAG="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--version TAG]"
            echo "Env overrides: UPSTREAM_TAG or WINGPANEL_TAG (defaults to installed wingpanel version, fallback 8.0.4)"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 2
            ;;
    esac
done

require_build_tools git meson ninja valac pkg-config

if [[ -z "$TAG" ]]; then
    TAG="$(detect_installed_pkg_version wingpanel wingpanel libwingpanel-9-0 libwingpanel-2.0-0 || true)"
    TAG="${TAG:-8.0.4}"
fi

echo "==> Building patched Wingpanel tag '${TAG}' on ${DISTRO_PRETTY} (Mutter API=${MUTTER_API:-unknown}, libdir=${MESON_LIBDIR})"

WORKDIR="$(mktemp -d -t pantheon-wingpanel-build.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

git clone --filter=blob:none https://github.com/elementary/wingpanel.git "$WORKDIR/src"
git -C "$WORKDIR/src" checkout "$TAG"

if is_mutter_51_plus; then
    echo "==> Detected Mutter ${MUTTER_API} (>= 51); applying Arch GTK4 + Mutter-51 patches..."
    git clone --depth 1 https://gitlab.archlinux.org/archlinux/packaging/packages/wingpanel.git "$WORKDIR/arch"
    git -C "$WORKDIR/src" cherry-pick -n \
        cd4852e3a28fa5b14dc2ea88810a4754d7e1d226 \
        1958f5d586bc947212c8822e47f22492d41e56d3 \
        8bc5eeb8f97c436494f744211046992d83a5e0b4 \
        8926c60ac819b12b45cca52ee59b63f7158ee403 || true
    if [[ -f "$WORKDIR/arch/wingpanel-mutter51.patch" ]]; then
        git -C "$WORKDIR/src" apply -3 "$WORKDIR/arch/wingpanel-mutter51.patch"
    fi
else
    echo "==> Detected Mutter ${MUTTER_API:-<51} (Debian/Ubuntu/elementary); building directly against system Wingpanel/Mutter."
fi

echo "==> Applying pantheon-plus Wingpanel patches..."
git -C "$WORKDIR/src" apply "$PATCH_ICON_THEME"
git -C "$WORKDIR/src" apply "$PATCH_POPOVER_FOCUS"
git -C "$WORKDIR/src" apply "$PATCH_POPOVER_ANIMATION"
git -C "$WORKDIR/src" apply "$PATCH_MONITOR_WIDTH"

meson setup "$WORKDIR/build" "$WORKDIR/src" \
    --prefix=/usr \
    --libdir="${MESON_LIBDIR}" \
    --libexecdir="${MESON_LIBDIR}" \
    --sbindir=bin \
    --buildtype=release \
    --auto-features=enabled \
    -Db_pie=true

meson compile -C "$WORKDIR/build"
meson install -C "$WORKDIR/build" --destdir "$WORKDIR/destdir"

BIN="$WORKDIR/destdir/usr/bin/io.elementary.wingpanel"
if [[ ! -f "$BIN" ]]; then
    echo "ERROR: Built io.elementary.wingpanel binary not found in staging destdir!" >&2
    exit 1
fi

if ldd -r "$BIN" 2>&1 | grep -E "undefined|not found"; then
    echo "ERROR: Unresolved symbols or missing shared libraries in built wingpanel binary!" >&2
    exit 1
fi

sudo install -Dm755 "$BIN" /usr/local/bin/io.elementary.wingpanel
echo "Installed /usr/local/bin/io.elementary.wingpanel."
echo "Restart wingpanel (e.g. \"pkill -f '^io\\.elementary\\.wingpanel$'\" — Gala respawns it automatically) to activate."
