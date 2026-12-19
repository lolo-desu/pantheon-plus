#!/usr/bin/env bash
set -euo pipefail

# Build and install patched io.elementary.dock into /usr/local/bin/io.elementary.dock
# Distro-agnostic: supports BOTH Arch/CachyOS and Debian/Ubuntu/elementary OS.
#
# Included Pantheon 8 enhancements (live-configured via ~/.config/pantheon-plus/settings.conf):
#   - Tray-aware single left-click window wake (dock_tray_wake=true): clicking a Dock launcher
#     with 0 mapped windows wakes its matching StatusNotifierItem / DBusMenu tray app instead
#     of spawning a duplicate instance
#   - Tray running indicator dot (dock_tray_dot=true): keeps the Dock running dot lit for apps
#     resident in the system tray even when their window is hidden
#   - Shift+Left-Click, Middle-Click, and Right-Click "打开新实例" / "New Instance" always
#     bypass tray wake and launch a fresh instance directly
#   - Centralized live settings in src/DockSettings.vala (watching ~/.config/pantheon-plus/ with
#     WATCH_MOVES + debounce, honoring XDG_CONFIG_HOME)
#   - Hover micro-zoom animation (dock_hover_zoom=true): continuous pointer-driven raised-cosine
#     wave (1.16x peak, -4px upward lift from bottom-center pivot, C1 outward anti-crowding
#     breathing, 0.92x/+1.5px tactile keycap press) with critically-damped springs on native
#     Gdk.FrameClock (200Hz GPU-composited Gtk.Snapshot transform, 0% idle CPU auto-stop)
#   - Virtual workspace management, Genie minimize & pull-to-window UX (pantheon-dock-pull-window-and-workspace-ux.patch):
#       * Active workspace bottom indicator dot (dock_workspace_active_dot=true): uniform workspace
#         card background/shadow with the exact same bottom indicator dot as app launchers
#       * Middle-click closes virtual desktop (dock_workspace_middle_click_delete=true, fallback
#         dock_workspace_right_click_delete) and migrates all non-sticky windows to adjacent workspace
#       * Right-click virtual desktop expands a macOS Dock folder-grid popover with draggable 48px
#         window tiles (left-click single-select, double-click/Enter focus, middle-click close,
#         Ctrl/Shift multi-select with stacked batch drag preview, drag single or batch onto
#         workspaces/'+' new workspace or out to desktop)
#       * Drag Dock app icons onto right-side virtual desktops (or '+' new workspace) to move windows
#       * Pull Dock app icons upward to smoothly morph into continuously dragged windows (dock_pull_to_window=true)
#       * Modifier-key (Ctrl/Shift/Alt) Dock icon reordering on Wayland + clean dimmed placeholder
#       * Click active Dock icon to minimize with macOS Genie Effect (tiiib exact icon coords & size)
#
# Installed to /usr/local/bin/io.elementary.dock (ahead of /usr/bin in Gala's PATH), so it
# survives package upgrades without touching system /usr/bin/io.elementary.dock.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

PATCH_TRAY_WAKE="${SCRIPT_DIR}/pantheon-dock-tray-wake-and-shift-new-instance.patch"
PATCH_HOVER_ZOOM="${SCRIPT_DIR}/pantheon-dock-hover-micro-zoom.patch"
PATCH_PULL_WS_UX="${SCRIPT_DIR}/pantheon-dock-pull-window-and-workspace-ux.patch"

TAG="${UPSTREAM_TAG:-${DOCK_TAG:-}}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version)
            TAG="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--version TAG]"
            echo "Env overrides: UPSTREAM_TAG or DOCK_TAG (defaults to installed pantheon-dock version, fallback 8.3.3)"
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
    TAG="$(detect_installed_pkg_version pantheon-dock io.elementary.dock elementary-dock pantheon-dock || true)"
    TAG="${TAG:-8.3.3}"
fi

echo "==> Building patched Pantheon Dock tag '${TAG}' on ${DISTRO_PRETTY} (libdir=${MESON_LIBDIR})"

WORKDIR="$(mktemp -d -t pantheon-dock-build.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

git clone --filter=blob:none --branch "$TAG" https://github.com/elementary/dock.git "$WORKDIR/src"

echo "==> Applying pantheon-plus Dock patches..."
git -C "$WORKDIR/src" apply "$PATCH_TRAY_WAKE"
git -C "$WORKDIR/src" apply "$PATCH_HOVER_ZOOM"
git -C "$WORKDIR/src" apply "$PATCH_PULL_WS_UX"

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

BIN="$WORKDIR/destdir/usr/bin/io.elementary.dock"
if [[ ! -f "$BIN" ]]; then
    echo "ERROR: Built io.elementary.dock binary not found in staging destdir!" >&2
    exit 1
fi

if ldd -r "$BIN" 2>&1 | grep -E "undefined|not found"; then
    echo "ERROR: Unresolved symbols or missing shared libraries in built dock binary!" >&2
    exit 1
fi

sudo install -Dm755 "$BIN" /usr/local/bin/io.elementary.dock.new
sudo mv -f /usr/local/bin/io.elementary.dock.new /usr/local/bin/io.elementary.dock
echo "Installed /usr/local/bin/io.elementary.dock."
echo "Restart dock (e.g. \"pkill -f '(^|/)io\\.elementary\\.dock($| )'\" — Gala respawns it automatically) to activate."
