#!/usr/bin/env bash
set -euo pipefail

# Build and install patched Gala binary (/usr/local/bin/gala) + libgala.so.0 (/usr/local/lib/gala/)
# Distro-agnostic: supports BOTH Arch/CachyOS (Mutter 51+) and Debian/Ubuntu (Mutter 14-18).
#
# Included Pantheon 8 fixes:
#   1. MultitaskingView mid-animation window-switch restack fix
#   2. Ignore unmapped/zero-sized Wayland windows in get_mru_window() + recalculate on window.shown
#   3. Load /usr/local/lib/gala/plugins overrides before system gala plugins dir
#   4. Semi-skeuomorphic Pantheon 8 Alt+Tab WindowSwitcher (Plan D + Line 1): no bottom caption,
#      concentric 16px/8px recessed frosted track + raised 3D keycap selected tile,
#      and 100% hollow pure-line double-rim window outline preview
#   5. Gala.Icon respects org.gnome.desktop.interface icon-theme (with live reload and "elementary"
#      fallback) via /usr/local/lib/gala/libgala.so.0 resolved through /usr/local/bin/gala's RUNPATH
#   6. Bottom-edge Dock reveal fix (destroy leaked Meta.Barrier & disconnect external HideTracker
#      signals on Dock restart, allow reveal when fullscreen window is not focused, fix bottom
#      barrier release threshold) + clicking Dock icons inside Multitasking View activates the
#      window (and auto-closes on newly launched / tray-woken normal windows)
#   7. Wingpanel (TOP exclusive panel) overlap auto-hide (keeps exclusive strut for maximized
#      windows, slides up when a non-maximized window crosses >4px into the top bar, reveals on
#      top-edge barrier push / popover / focus) + root-level HideTracker modal & grab-op suppression
#      (removes edge barriers and ignores hover/triggers during Gala modals such as Win+Shift+S
#      libpantheon-snip.so and during window drags)
#   8. Crisp micro-animations for pantheon-launcher (io.elementary.pantheon.launcher)
#      and pantheon-clip (io.elementary.pantheon.clip): 130ms EASE_OUT_CUBIC open
#      (pivot 0.5/0.25, opacity 0->255, scale 0.975->1.0, translation-y 6->0) and
#      100ms EASE_IN_CUBIC close (opacity 255->0, scale 1.0->0.98, translation-y 0->4)
#   9. Dock icon pull-to-window frosted glass preview card (Gala.DockPullPreviewActor with
#      Dock-matched Gaussian blur, protruding bottom 52px app icon & layered drop shadows,
#      320ms EASE_OUT_EXPO bloom, bottom cancel zone) + DesktopIntegration D-Bus hooks
#      (BeginDockIconDrag / EndDockIconDrag / DockIconDragPulled / DockIconDragReleased /
#      EmergeWindowFromPoint / CloseWindow) + 340ms EASE_OUT_EXPO cross-morph on release
#      into a comfortable fixed floating window size (with 3.5s resting preview for launches)
#  10. Compositor Gaussian background blur for io.elementary.dock's workspace grid popup via
#      Gala.BlurManager (BLUR_RADIUS=12 BackgroundBlurEffect matching the Dock bar) +
#      DesktopIntegration SetDockPopoverBlur / SetDockPopoverBlurOpacity D-Bus hooks and
#      leak-free transient window lifecycle / morph-synchronized opacity & scale animations
#  11. GPU-accelerated macOS Genie Effect ("神奇效果") for window minimize (340ms) & unminimize
#      (320ms) via Gala.GenieEffect (Clutter.DeformEffect 12x48 cosine S-curve mesh, outermost
#      effect wrapping gala-rounded-corners with zero bottom clipping) + DesktopIntegration
#      MinimizeWindow(uid, target_x, target_y, icon_size, has_target) exact Dock icon targeting
#
# Installs user-level systemd drop-ins for BOTH io.elementary.gala@wayland.service and
# io.elementary.gala@x11.service so it survives package upgrades and does NOT touch system
# /usr/lib*/libgala.so.0 or interrupt live Wayland/X11 sessions.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

PATCH_OVERVIEW="${SCRIPT_DIR}/gala-multitaskingview-mid-animation-restack.patch"
PATCH_MRU_PLUGINS="${SCRIPT_DIR}/gala-mru-unmapped-and-local-plugins.patch"
PATCH_WINDOW_SWITCHER="${SCRIPT_DIR}/gala-windowswitcher-clean-concentric-xfce-preview.patch"
PATCH_ICON_THEME="${SCRIPT_DIR}/gala-icon-respect-user-theme.patch"
PATCH_DOCK_MULTITASKING_BARRIER="${SCRIPT_DIR}/gala-multitaskingview-dock-activate-and-barrier-fix.patch"
PATCH_WINGPANEL_OVERLAP_MODAL="${SCRIPT_DIR}/gala-wingpanel-overlap-autohide-and-modal-barrier.patch"
PATCH_FAST_LAUNCHER_ANIM="${SCRIPT_DIR}/gala-fast-launcher-animation.patch"
PATCH_DOCK_PULL_EMERGE="${SCRIPT_DIR}/gala-dock-pull-to-window-emerge.patch"
PATCH_DOCK_POPOVER_BLUR="${SCRIPT_DIR}/gala-dock-popover-gaussian-blur.patch"
PATCH_MACOS_GENIE_MINIMIZE="${SCRIPT_DIR}/gala-macos-genie-minimize.patch"
DROPIN_SRC="${SCRIPT_DIR}/fix-overview-switch.conf"

TAG="${UPSTREAM_TAG:-${GALA_TAG:-}}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version)
            TAG="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--version TAG]"
            echo "Env overrides: UPSTREAM_TAG or GALA_TAG (defaults to installed gala version, fallback 8.6.2)"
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
    TAG="$(detect_installed_pkg_version gala gala libgala0 || true)"
    TAG="${TAG:-8.6.2}"
fi

DROPIN_WAYLAND_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/io.elementary.gala@wayland.service.d"
DROPIN_WAYLAND_FILE="${DROPIN_WAYLAND_DIR}/fix-overview-switch.conf"
DROPIN_X11_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/io.elementary.gala@x11.service.d"
DROPIN_X11_FILE="${DROPIN_X11_DIR}/fix-overview-switch.conf"

echo "==> Building patched Gala tag '${TAG}' on ${DISTRO_PRETTY} (Mutter API=${MUTTER_API:-unknown}, libdir=${MESON_LIBDIR})"

WORKDIR="$(mktemp -d -t pantheon-gala-build.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

git clone --filter=blob:none https://github.com/elementary/gala.git "$WORKDIR/src"
git -C "$WORKDIR/src" checkout "$TAG"

# Arch/CachyOS Mutter 51+ compatibility patches are ONLY applied when MUTTER_API >= 51.
# On Debian Trixie/Sid / elementary OS (Mutter 14-17), Gala builds directly against Debian's Mutter.
if is_mutter_51_plus; then
    echo "==> Detected Mutter ${MUTTER_API} (>= 51); applying Arch Mutter-51 compatibility patches..."
    git clone --depth 1 https://gitlab.archlinux.org/archlinux/packaging/packages/gala.git "$WORKDIR/arch"
    git -C "$WORKDIR/src" cherry-pick -n \
        736331b205c8c02b333d4ba6d0310a5b33ff84fe \
        8d33bc9cecc19f260957d31618746faf11278921 \
        89e217eb1b1e17071520fc5d73573e73e6043495 \
        7aefbba6b7c35cc5b16efc8d5ea24bc2c6e682ea \
        0fa3daaa43ac8c832952d45acb558266d96bd3db || true
    if [[ -f "$WORKDIR/arch/gala-fix-logout-crash.patch" ]]; then
        git -C "$WORKDIR/src" apply "$WORKDIR/arch/gala-fix-logout-crash.patch" || true
    fi
    if [[ -f "$WORKDIR/arch/gala-mutter51.patch" ]]; then
        git -C "$WORKDIR/src" apply "$WORKDIR/arch/gala-mutter51.patch"
    fi
else
    echo "==> Detected Mutter ${MUTTER_API:-<51} (Debian/Ubuntu/elementary); building directly against system Mutter."
fi

echo "==> Applying pantheon-plus Gala patches..."
git -C "$WORKDIR/src" apply "$PATCH_OVERVIEW"
git -C "$WORKDIR/src" apply "$PATCH_MRU_PLUGINS"
git -C "$WORKDIR/src" apply "$PATCH_WINDOW_SWITCHER"
git -C "$WORKDIR/src" apply "$PATCH_ICON_THEME"
git -C "$WORKDIR/src" apply "$PATCH_DOCK_MULTITASKING_BARRIER"
git -C "$WORKDIR/src" apply "$PATCH_WINGPANEL_OVERLAP_MODAL"
git -C "$WORKDIR/src" apply "$PATCH_FAST_LAUNCHER_ANIM"
git -C "$WORKDIR/src" apply "$PATCH_DOCK_PULL_EMERGE"
git -C "$WORKDIR/src" apply "$PATCH_DOCK_POPOVER_BLUR"
git -C "$WORKDIR/src" apply "$PATCH_MACOS_GENIE_MINIMIZE"

# Configure with --prefix=/usr and distro libdir so PLUGINDIR and LOCALEDIR match system Gala,
# then stage via --destdir so Meson strips build-tree RPATH and sets install_rpath.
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

BIN="$WORKDIR/destdir/usr/bin/gala"
LIB="$(find "$WORKDIR/destdir/usr" -maxdepth 4 -type f -name 'libgala.so.0.*' | head -n1 || true)"
if [[ -z "$LIB" ]]; then
    LIB="$(find "$WORKDIR/destdir/usr" -maxdepth 4 -type f -name 'libgala.so.*' | head -n1 || true)"
fi
if [[ -z "$LIB" || ! -f "$BIN" ]]; then
    echo "ERROR: Built gala binary or libgala shared library not found in staging destdir!" >&2
    exit 1
fi

LIB_BASENAME="$(basename "$LIB")"
sudo install -Dm755 "$LIB" "/usr/local/lib/gala/${LIB_BASENAME}.new"
sudo mv -f "/usr/local/lib/gala/${LIB_BASENAME}.new" "/usr/local/lib/gala/${LIB_BASENAME}"
sudo ln -sfn "${LIB_BASENAME}" /usr/local/lib/gala/libgala.so.0

if ldd -r /usr/local/lib/gala/libgala.so.0 2>&1 | grep -E "undefined|not found"; then
    echo "ERROR: Unresolved symbols or missing shared libraries in built libgala.so.0!" >&2
    exit 1
fi

if ldd -r "$BIN" 2>&1 | grep -E "undefined|not found"; then
    echo "ERROR: Unresolved symbols or missing shared libraries in built gala binary!" >&2
    exit 1
fi

if ! ldd "$BIN" | grep -q "libgala.so.0 => /usr/local/lib/gala/libgala.so.0"; then
    echo "ERROR: Built gala binary does not resolve libgala.so.0 from /usr/local/lib/gala/!" >&2
    ldd "$BIN" | grep libgala >&2 || true
    exit 1
fi

sudo install -Dm755 "$BIN" /usr/local/bin/gala.new
sudo mv -f /usr/local/bin/gala.new /usr/local/bin/gala

mkdir -p "$DROPIN_WAYLAND_DIR" "$DROPIN_X11_DIR"
install -m 644 "$DROPIN_SRC" "$DROPIN_WAYLAND_FILE"
install -m 644 "$DROPIN_SRC" "$DROPIN_X11_FILE"

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload || true
fi

echo "Installed /usr/local/bin/gala, /usr/local/lib/gala/${LIB_BASENAME}, ${DROPIN_WAYLAND_FILE}, and ${DROPIN_X11_FILE}."
echo "NOTE: Gala was NOT restarted to protect your live Wayland/X11 session. Re-login or reboot to activate."
