#!/usr/bin/env bash
set -euo pipefail

# Build and install patched io.elementary.notifications into /usr/local/bin/
# Distro-agnostic: supports Arch/CachyOS & Debian/Ubuntu.
# Fixes blank OSD icons (Volume / Mic) caused by libnotify >= 0.8.8 sending
# notification icons in hints["image-path"] when spec_version >= 1.3.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

PATCH_FILE="${SCRIPT_DIR}/pantheon-notifications-libnotify-image-path.patch"

TAG="${UPSTREAM_TAG:-${PANTHEON_NOTIFICATIONS_TAG:-}}"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version)
            TAG="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 [--version TAG]"
            echo "Env overrides: UPSTREAM_TAG or PANTHEON_NOTIFICATIONS_TAG (defaults to installed version, fallback 8.1.2)"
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
    TAG="$(detect_installed_pkg_version pantheon-notifications elementary-notifications io.elementary.notifications || true)"
    TAG="${TAG:-8.1.2}"
fi

echo "==> Building patched io.elementary.notifications tag '${TAG}' on ${DISTRO_PRETTY}..."

WORKDIR="$(mktemp -d -t pantheon-notifications-build.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

git clone --depth 1 --branch "$TAG" https://github.com/elementary/notifications.git "$WORKDIR/src"
git -C "$WORKDIR/src" apply "$PATCH_FILE"

meson setup "$WORKDIR/build" "$WORKDIR/src" --prefix=/usr/local --buildtype=release
ninja -C "$WORKDIR/build" io.elementary.notifications

sudo install -Dm755 "$WORKDIR/build/io.elementary.notifications" /usr/local/bin/io.elementary.notifications
echo "Installed /usr/local/bin/io.elementary.notifications (Gala will respawn it automatically if restarted)."
