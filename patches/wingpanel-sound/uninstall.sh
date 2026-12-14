#!/usr/bin/env bash
# Restore the stock Wingpanel sound indicator and remove distro upgrade protection
# (pacman hook on Arch/CachyOS, dpkg-divert on Debian/Ubuntu).

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

INDICATORS_DIR="${WINGPANEL_INDICATORS_DIR}"
LOCAL_DIR="/usr/local/lib/$(basename "$INDICATORS_DIR")"
TARGET_SO="${INDICATORS_DIR}/libsound.so"
LOCAL_SO="${LOCAL_DIR}/libsound.so"
BACKUP_SO="${LOCAL_DIR}/libsound.so.orig"

if [[ "$DISTRO_FAMILY" == "debian" ]] && command -v dpkg-divert >/dev/null 2>&1; then
    echo "==> Removing patched ${TARGET_SO} and reverting dpkg-divert..."
    sudo rm -f "$TARGET_SO" "$LOCAL_SO"
    if dpkg-divert --list "$TARGET_SO" | grep -Fq "$TARGET_SO"; then
        sudo dpkg-divert --local --rename --remove "$TARGET_SO"
    else
        echo "Note: no active dpkg-divert found for ${TARGET_SO}."
        echo "Reinstall the stock package if needed: sudo apt install --reinstall wingpanel-indicator-sound"
    fi
else
    echo "==> Removing pacman hook..."
    sudo rm -f /etc/pacman.d/hooks/92-wingpanel-sound-plus.hook

    if [[ -f "$BACKUP_SO" ]]; then
        echo "==> Restoring stock indicator from ${BACKUP_SO}..."
        sudo install -m 755 "$BACKUP_SO" "${TARGET_SO}.orig.tmp"
        sudo mv -f "${TARGET_SO}.orig.tmp" "$TARGET_SO"
        sudo rm -f "$BACKUP_SO" "$LOCAL_SO"
    else
        echo "Warning: backup ${BACKUP_SO} not found." >&2
        echo "Reinstall the stock package with: sudo pacman -S wingpanel-indicator-sound" >&2
        sudo rm -f "$LOCAL_SO"
    fi
fi

echo "==> Restarting io.elementary.wingpanel..."
pkill -f '(^|/)io\.elementary\.wingpanel($| )' 2>/dev/null || true

echo "==> Restored."
