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
#   - Deterministic right-bar indicator order: places "control-center" right after power/bluetooth
#     and pins "messages" (notifications) permanently at the far right edge
#
# Installed to /usr/local/bin/io.elementary.wingpanel (ahead of /usr/bin in Gala's PATH), so it
# survives package upgrades without touching system /usr/bin/io.elementary.wingpanel.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"
# shellcheck source=./build-wingpanel-common.sh
source "${SCRIPT_DIR}/build-wingpanel-common.sh"

PATCH_ICON_THEME="${SCRIPT_DIR}/wingpanel-respect-icon-theme.patch"
PATCH_POPOVER_FOCUS="${SCRIPT_DIR}/wingpanel-wayland-popover-focus.patch"
PATCH_POPOVER_ANIMATION="${SCRIPT_DIR}/wingpanel-popover-animation-and-arrow.patch"
PATCH_MONITOR_WIDTH="${SCRIPT_DIR}/wingpanel-monitor-hotplug-width-fix.patch"
PATCH_INDICATOR_ORDER="${SCRIPT_DIR}/wingpanel-indicator-order.patch"

wingpanel_parse_common_args "$@"
require_build_tools git meson ninja valac pkg-config
wingpanel_resolve_tag

echo "==> Building patched Wingpanel tag '${WINGPANEL_BUILD_TAG}' on ${DISTRO_PRETTY} (Mutter API=${MUTTER_API:-unknown}, libdir=${MESON_LIBDIR})"

WORKDIR="$(mktemp -d -t pantheon-wingpanel-build.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

wingpanel_fetch_and_prepare_source "$WORKDIR" "$WINGPANEL_BUILD_TAG"

echo "==> Applying pantheon-plus Wingpanel patches..."
git -C "$WORKDIR/src" apply "$PATCH_ICON_THEME"
git -C "$WORKDIR/src" apply "$PATCH_POPOVER_FOCUS"
git -C "$WORKDIR/src" apply "$PATCH_POPOVER_ANIMATION"
git -C "$WORKDIR/src" apply "$PATCH_MONITOR_WIDTH"
git -C "$WORKDIR/src" apply "$PATCH_INDICATOR_ORDER"

wingpanel_meson_build_and_stage "$WORKDIR" -Db_pie=true

BIN="$WORKDIR/destdir/usr/bin/io.elementary.wingpanel"
if [[ ! -f "$BIN" ]]; then
    echo "ERROR: Built io.elementary.wingpanel binary not found in staging destdir!" >&2
    exit 1
fi

if ldd -r "$BIN" 2>&1 | grep -iE "undefined|not found"; then
    echo "ERROR: Unresolved symbols or missing shared libraries in built wingpanel binary!" >&2
    exit 1
fi

sudo install -Dm755 "$BIN" /usr/local/bin/io.elementary.wingpanel
echo "Installed /usr/local/bin/io.elementary.wingpanel."
echo "Restart wingpanel (e.g. \"pkill -f '(^|/)io\\.elementary\\.wingpanel($| )'\" — Gala respawns it automatically) to activate."
