#!/usr/bin/env bash
# Build and install the Simplified Chinese Wingpanel datetime indicator plugin
# (e.g. "12月13日, 周日 4:20 凌晨") for elementary OS Pantheon 8 (Arch/CachyOS & Debian/Ubuntu).
#
# - Queries Wingpanel's indicatorsdir dynamically via pkg-config (/usr/lib/wingpanel-9 on Arch,
#   /usr/lib/<multiarch>/wingpanel or wingpanel-9 on Debian/Ubuntu)
# - Stores the built binary at /usr/local/lib/<indicators-basename>/libdatetime.so
# - Arch/CachyOS: backs up stock libdatetime.so and installs a pacman PostTransaction hook
#   (/etc/pacman.d/hooks/90-wingpanel-datetime-zh.hook)
# - Debian/Ubuntu: registers a dpkg-divert (--local --rename --add) on libdatetime.so so
#   apt upgrades safely divert upstream updates to libdatetime.so.distrib without overwriting ours
# - Optionally switches user clock format to 12h (AccountsService + GSettings)

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
# shellcheck source=../../lib/distro.sh
source "${REPO_ROOT}/lib/distro.sh"

UPSTREAM_REPO="${UPSTREAM_REPO:-https://github.com/elementary/wingpanel-indicator-datetime.git}"
UPSTREAM_REF="${UPSTREAM_REF:-main}"
SOURCE_DIR=""
SET_12H="${SET_12H:-0}"
RESTART_PANEL=1

while [[ $# -gt 0 ]]; do
    case "$1" in
        --source-dir)
            SOURCE_DIR="$2"
            shift 2
            ;;
        --version|--ref)
            UPSTREAM_REF="$2"
            shift 2
            ;;
        --12h)
            SET_12H=1
            shift
            ;;
        --no-12h)
            SET_12H=0
            shift
            ;;
        --no-restart)
            RESTART_PANEL=0
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [--source-dir PATH] [--ref TAG|BRANCH] [--12h|--no-12h] [--no-restart]"
            echo "Env:   SET_12H=1 (default 0) to opt into switching system clock format to 12h"
            exit 0
            ;;
        *)
            echo "Usage: $0 [--source-dir PATH] [--ref TAG|BRANCH] [--12h|--no-12h] [--no-restart]" >&2
            exit 2
            ;;
    esac
done

require_build_tools git meson ninja valac pkg-config python3 patch

INDICATORS_DIR="${WINGPANEL_INDICATORS_DIR}"
LOCAL_DIR="/usr/local/lib/$(basename "$INDICATORS_DIR")"
TARGET_SO="${INDICATORS_DIR}/libdatetime.so"
LOCAL_SO="${LOCAL_DIR}/libdatetime.so"
BACKUP_SO="${LOCAL_DIR}/libdatetime.so.orig"

echo "==> Detected distro: ${DISTRO_PRETTY} (${DISTRO_FAMILY})"
echo "==> Wingpanel indicators dir: ${INDICATORS_DIR} (pc=${WINGPANEL_PC})"

WORKDIR="$(mktemp -d -t wingpanel-datetime-zh.XXXXXX)"
cleanup() {
    rm -rf "$WORKDIR"
}
trap cleanup EXIT

if [[ -n "$SOURCE_DIR" ]]; then
    echo "==> Copying upstream source from $SOURCE_DIR..."
    cp -a "$SOURCE_DIR" "$WORKDIR/src"
    rm -rf "$WORKDIR/src/build"
    if [[ -d "$WORKDIR/src/.git" ]]; then
        git -C "$WORKDIR/src" checkout -- . 2>/dev/null || true
    fi
else
    echo "==> Cloning $UPSTREAM_REPO ($UPSTREAM_REF)..."
    git clone --depth 1 --branch "$UPSTREAM_REF" "$UPSTREAM_REPO" "$WORKDIR/src"
fi

echo "==> Applying wingpanel-datetime-zh.patch..."
patch -d "$WORKDIR/src" -p1 < "${SCRIPT_DIR}/wingpanel-datetime-zh.patch"

# Auto-adapt Wingpanel.ServerType vs Wingpanel.IndicatorManager.ServerType for Wingpanel 8.0.x vs 9.x
WINGPANEL_VAPI=""
for cand in "/usr/share/vala/vapi/${WINGPANEL_PC}.vapi" "/usr/local/share/vala/vapi/${WINGPANEL_PC}.vapi" "/usr/share/vala/vapi/wingpanel-9.vapi" "/usr/share/vala/vapi/wingpanel.vapi"; do
    if [[ -f "$cand" ]]; then
        WINGPANEL_VAPI="$cand"
        break
    fi
done
if [[ -n "$WINGPANEL_VAPI" ]] && ! grep -q '^	public enum ServerType' "$WINGPANEL_VAPI"; then
    echo "==> Adapting Indicator.vala for Wingpanel 8.0.x (Wingpanel.IndicatorManager.ServerType)..."
    sed -i 's/Wingpanel\.ServerType/Wingpanel.IndicatorManager.ServerType/g' "$WORKDIR/src/src/Indicator.vala"
fi

echo "==> Building libdatetime.so..."
meson setup "$WORKDIR/build" "$WORKDIR/src" --prefix=/usr --libdir="${MESON_LIBDIR}" --buildtype=release
ninja -C "$WORKDIR/build" libdatetime.so

echo "==> Running unit verification on compiled libdatetime.so..."
python3 "${SCRIPT_DIR}/verify-format.py" "$WORKDIR/build/libdatetime.so"

echo "==> Installing to ${LOCAL_SO} and ${TARGET_SO}..."
sudo mkdir -p "$LOCAL_DIR" "$INDICATORS_DIR"
sudo install -m 755 "$WORKDIR/build/libdatetime.so" "$LOCAL_SO"

if [[ "$DISTRO_FAMILY" == "debian" ]] && command -v dpkg-divert >/dev/null 2>&1; then
    if ! dpkg-divert --list "$TARGET_SO" | grep -Fq "$TARGET_SO"; then
        echo "==> Registering dpkg-divert on ${TARGET_SO} (protects across apt upgrades)..."
        sudo dpkg-divert --local --rename --add "$TARGET_SO"
    else
        echo "==> Existing dpkg-divert already active for ${TARGET_SO}."
    fi
    sudo install -m 755 "$LOCAL_SO" "${TARGET_SO}.zh.tmp"
    sudo mv -f "${TARGET_SO}.zh.tmp" "$TARGET_SO"
else
    if [[ -f "$TARGET_SO" && ! -f "$BACKUP_SO" ]]; then
        echo "    Backing up stock indicator to ${BACKUP_SO}"
        sudo install -m 755 "$TARGET_SO" "$BACKUP_SO"
    fi
    sudo install -m 755 "$LOCAL_SO" "${TARGET_SO}.zh.tmp"
    sudo mv -f "${TARGET_SO}.zh.tmp" "$TARGET_SO"

    if [[ -d /etc/pacman.d ]]; then
        echo "==> Installing pacman hook /etc/pacman.d/hooks/90-wingpanel-datetime-zh.hook..."
        sudo mkdir -p /etc/pacman.d/hooks
        TARGET_REL="${TARGET_SO#/}"
        sudo tee /etc/pacman.d/hooks/90-wingpanel-datetime-zh.hook >/dev/null <<EOF
[Trigger]
Operation = Install
Operation = Upgrade
Type = Path
Target = ${TARGET_REL}

[Action]
Description = Re-applying Simplified Chinese Wingpanel datetime indicator (${LOCAL_SO})...
When = PostTransaction
Exec = /bin/sh -c 'if [ -f ${LOCAL_SO} ] && [ -f ${TARGET_SO} ]; then cp -f ${TARGET_SO} ${BACKUP_SO} && install -m 755 ${LOCAL_SO} ${TARGET_SO}.zh.tmp && mv -f ${TARGET_SO}.zh.tmp ${TARGET_SO}; fi'
EOF
        sudo chmod 644 /etc/pacman.d/hooks/90-wingpanel-datetime-zh.hook
    fi
fi

echo "==> Verifying installed ${TARGET_SO}..."
python3 "${SCRIPT_DIR}/verify-format.py" "$TARGET_SO"

if [[ "$SET_12H" -eq 1 ]]; then
    echo "==> Setting user time format to 12h (AccountsService + GSettings)..."
    if command -v gdbus >/dev/null 2>&1; then
        USER_OBJ="$(gdbus call --system \
            --dest org.freedesktop.Accounts \
            --object-path /org/freedesktop/Accounts \
            --method org.freedesktop.Accounts.FindUserByName "$(whoami)" 2>/dev/null \
            | sed -nE "s/.*'(\/org\/freedesktop\/Accounts\/[^']+)'.*/\1/p" || true)"
        if [[ -n "$USER_OBJ" ]]; then
            gdbus call --system \
                --dest org.freedesktop.Accounts \
                --object-path "$USER_OBJ" \
                --method org.freedesktop.DBus.Properties.Set \
                io.elementary.pantheon.AccountsService TimeFormat "<'12h'>" >/dev/null 2>&1 || true
        fi
    fi
    gsettings set org.gnome.desktop.interface clock-format '12h' 2>/dev/null || true
    gsettings set io.elementary.desktop.wingpanel.datetime clock-format '12h' 2>/dev/null || true
fi

if [[ "$RESTART_PANEL" -eq 1 ]]; then
    echo "==> Restarting io.elementary.wingpanel (Gala respawns it automatically)..."
    pkill -f '(^|/)io\.elementary\.wingpanel($| )' 2>/dev/null || true
fi

echo "==> Done! Live panel now displays natural Simplified Chinese date & time."
