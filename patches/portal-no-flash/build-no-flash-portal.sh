#!/usr/bin/env bash
# Build and install a patched xdg-desktop-portal-pantheon binary to /usr/local/lib/
# with Gala's full-screen white screenshot flash disabled (flash = false).
# Distro-agnostic: supports Arch/CachyOS & Debian/Ubuntu.
#
# Leaves system package files untouched; uses a systemd user drop-in
# (~/.config/systemd/user/xdg-desktop-portal-pantheon.service.d/no-flash.conf).

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

PORTALS_REPO="${PORTALS_REPO:-https://github.com/elementary/portals.git}"
PORTALS_REF="${UPSTREAM_TAG:-${PORTALS_REF:-}}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --version|--ref)
            PORTALS_REF="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--version TAG]"
            echo "Env overrides: UPSTREAM_TAG or PORTALS_REF (defaults to installed package tag or upstream main)"
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 2
            ;;
    esac
done

require_build_tools git meson ninja valac python3 pkg-config

if [[ -z "$PORTALS_REF" ]]; then
    PORTALS_REF="$(detect_installed_pkg_version xdg-desktop-portal-pantheon xdg-desktop-portal-pantheon || true)"
fi

WORKDIR="$(mktemp -d -t pantheon-portal-no-flash.XXXXXX)"
cleanup() {
    rm -rf "$WORKDIR"
}
trap cleanup EXIT

echo "==> Cloning $PORTALS_REPO (${PORTALS_REF:-default branch}) into $WORKDIR..."
if [[ -n "$PORTALS_REF" ]]; then
    if ! git clone --depth 1 --branch "$PORTALS_REF" "$PORTALS_REPO" "$WORKDIR/portals" 2>/dev/null; then
        echo "Note: tag '${PORTALS_REF}' not found upstream; falling back to default branch."
        rm -rf "$WORKDIR/portals"
        git clone --depth 1 "$PORTALS_REPO" "$WORKDIR/portals"
    fi
else
    git clone --depth 1 "$PORTALS_REPO" "$WORKDIR/portals"
fi

PORTAL_VALA="$WORKDIR/portals/src/Screenshot/Portal.vala"
if [[ ! -f "$PORTAL_VALA" ]]; then
    echo "Error: $PORTAL_VALA not found." >&2
    exit 1
fi

echo "==> Applying 3-line flash=false patch to src/Screenshot/Portal.vala..."
python3 - "$PORTAL_VALA" <<'PY'
import sys
from pathlib import Path

path = Path(sys.argv[1])
src = path.read_text(encoding="utf-8")

replacements = [
    (
        "screenshot_proxy.screenshot (grab_pointer, true, tmp_filename",
        "screenshot_proxy.screenshot (grab_pointer, false, tmp_filename",
    ),
    (
        "screenshot_proxy.screenshot_window (true, grab_pointer, true, tmp_filename",
        "screenshot_proxy.screenshot_window (true, grab_pointer, false, tmp_filename",
    ),
    (
        "screenshot_proxy.screenshot_area_with_cursor (x, y, width, height, grab_pointer, true, tmp_filename",
        "screenshot_proxy.screenshot_area_with_cursor (x, y, width, height, grab_pointer, false, tmp_filename",
    ),
]

patched = src
for old, new in replacements:
    if old not in patched:
        sys.stderr.write(f"Error: expected pattern not found in {path}:\n  {old}\n")
        sys.exit(1)
    patched = patched.replace(old, new, 1)

path.write_text(patched, encoding="utf-8")
PY

echo "==> Diff verification:"
git -C "$WORKDIR/portals" --no-pager diff src/Screenshot/Portal.vala

echo "==> Building with Meson & Ninja..."
meson setup "$WORKDIR/portals/build" "$WORKDIR/portals" --prefix=/usr/local --buildtype=release
ninja -C "$WORKDIR/portals/build" src/xdg-desktop-portal-pantheon

echo "==> Installing patched binary to /usr/local/lib/xdg-desktop-portal-pantheon (requires sudo)..."
sudo install -Dm755 \
    "$WORKDIR/portals/build/src/xdg-desktop-portal-pantheon" \
    /usr/local/lib/xdg-desktop-portal-pantheon

DROPIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/xdg-desktop-portal-pantheon.service.d"
echo "==> Installing systemd user drop-in to $DROPIN_DIR/no-flash.conf..."
mkdir -p "$DROPIN_DIR"
install -m644 "$SCRIPT_DIR/no-flash.conf" "$DROPIN_DIR/no-flash.conf"

if command -v systemctl >/dev/null 2>&1; then
    echo "==> Reloading and restarting xdg-desktop-portal-pantheon.service..."
    systemctl --user daemon-reload || true
    systemctl --user restart xdg-desktop-portal-pantheon.service || true
    echo "==> Done! Active ExecStart:"
    systemctl --user cat xdg-desktop-portal-pantheon.service || true
else
    echo "==> Done! Installed binary and drop-in."
fi
