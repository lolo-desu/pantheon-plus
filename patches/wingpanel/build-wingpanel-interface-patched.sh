#!/usr/bin/env bash
set -euo pipefail

# Build and install patched Wingpanel Gala plugin into /usr/local/lib/gala/plugins/libwingpanel-interface.so
# Distro-agnostic: supports BOTH Arch/CachyOS (Mutter 51+) and Debian/Ubuntu (Mutter 14-18).
#
# Installs ONLY to /usr/local/lib/gala/plugins/ so it survives package upgrades and does NOT
# touch system-owned libwingpanel-interface.so or interrupt live Gala.
# Loaded automatically with priority over system gala plugins by patched /usr/local/bin/gala.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

PATCH_NO_FLASH="${SCRIPT_DIR}/wingpanel-interface-no-fullscreen-flash.patch"
PATCH_TOUCH_BLACK="${SCRIPT_DIR}/wingpanel-interface-touch-black-background.patch"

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

echo "==> Building patched libwingpanel-interface.so tag '${TAG}' on ${DISTRO_PRETTY} (Mutter API=${MUTTER_API:-unknown}, libdir=${MESON_LIBDIR})"

WORKDIR="$(mktemp -d -t pantheon-wingpanel-iface.XXXXXX)"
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
    echo "==> Detected Mutter ${MUTTER_API:-<51} (Debian/Ubuntu/elementary); building directly against system Mutter."
fi

echo "==> Applying wingpanel-interface patches..."
git -C "$WORKDIR/src" apply "$PATCH_NO_FLASH"
git -C "$WORKDIR/src" apply "$PATCH_TOUCH_BLACK"

meson setup "$WORKDIR/build" "$WORKDIR/src" \
    --prefix=/usr \
    --libdir="${MESON_LIBDIR}" \
    --libexecdir="${MESON_LIBDIR}" \
    --sbindir=bin \
    --buildtype=release \
    --auto-features=enabled

meson compile -C "$WORKDIR/build"
meson install -C "$WORKDIR/build" --destdir "$WORKDIR/destdir"

PLUGIN="$(find "$WORKDIR/destdir/usr" -type f -name 'libwingpanel-interface.so' | head -n1 || true)"
if [[ -z "$PLUGIN" || ! -f "$PLUGIN" ]]; then
    echo "ERROR: Built libwingpanel-interface.so not found in staging destdir!" >&2
    exit 1
fi

if ldd -r "$PLUGIN" 2>&1 | grep -iE "undefined|not found"; then
    echo "ERROR: Unresolved symbols or missing shared libraries in built libwingpanel-interface.so!" >&2
    exit 1
fi

sudo install -Dm755 "$PLUGIN" "${LOCAL_GALA_PLUGINS_DIR}/libwingpanel-interface.so.new"
sudo mv -f "${LOCAL_GALA_PLUGINS_DIR}/libwingpanel-interface.so.new" "${LOCAL_GALA_PLUGINS_DIR}/libwingpanel-interface.so"

echo "Installed ${LOCAL_GALA_PLUGINS_DIR}/libwingpanel-interface.so (upgrade-safe)."
echo "NOTE: Gala was NOT restarted (restarting terminates Wayland). Re-login or reboot to activate."
