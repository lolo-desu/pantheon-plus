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
# shellcheck source=./build-wingpanel-common.sh
source "${SCRIPT_DIR}/build-wingpanel-common.sh"

PATCH_NO_FLASH="${SCRIPT_DIR}/wingpanel-interface-no-fullscreen-flash.patch"
PATCH_TOUCH_BLACK="${SCRIPT_DIR}/wingpanel-interface-touch-black-background.patch"

wingpanel_parse_common_args "$@"
require_build_tools git meson ninja valac pkg-config
wingpanel_resolve_tag

echo "==> Building patched libwingpanel-interface.so tag '${WINGPANEL_BUILD_TAG}' on ${DISTRO_PRETTY} (Mutter API=${MUTTER_API:-unknown}, libdir=${MESON_LIBDIR})"

WORKDIR="$(mktemp -d -t pantheon-wingpanel-iface.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

wingpanel_fetch_and_prepare_source "$WORKDIR" "$WINGPANEL_BUILD_TAG"

echo "==> Applying wingpanel-interface patches..."
git -C "$WORKDIR/src" apply "$PATCH_NO_FLASH"
git -C "$WORKDIR/src" apply "$PATCH_TOUCH_BLACK"

wingpanel_meson_build_and_stage "$WORKDIR"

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
