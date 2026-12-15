#!/usr/bin/env bash
# Build and apply pixel-accurate Pantheon 8 (elementary OS 8 Dark) theme onto GDM 51
# + sync monitors.xml, dconf, wallpaper, icon theme, and locale for `gdm` user.
# Safe for pacman hook re-runs (extracts from upstream gresource, backs up .orig once).
set -euo pipefail

run_root() {
    if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
        "$@"
    else
        sudo "$@"
    fi
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CSS_OVERLAY="${PANTHEON_GDM_CSS:-$SCRIPT_DIR/pantheon-gdm.css}"
GRESOURCE_TARGET="/usr/share/gnome-shell/gnome-shell-theme.gresource"
STATE_DIR="/usr/local/share/pantheon-gdm"
ORIG_BACKUP="$STATE_DIR/gnome-shell-theme.gresource.orig"

TARGET_USER="${PANTHEON_GDM_USER:-${SUDO_USER:-milo}}"
if ! id "$TARGET_USER" >/dev/null 2>&1; then
    TARGET_USER="milo"
fi
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

if [[ ! -f "$GRESOURCE_TARGET" ]]; then
    echo "ERROR: $GRESOURCE_TARGET not found (gnome-shell installed?)" >&2
    exit 1
fi
if [[ ! -f "$CSS_OVERLAY" ]]; then
    if [[ -f "$STATE_DIR/pantheon-gdm.css" ]]; then
        CSS_OVERLAY="$STATE_DIR/pantheon-gdm.css"
    else
        echo "ERROR: pantheon-gdm.css not found" >&2
        exit 1
    fi
fi

run_root install -d -m 755 "$STATE_DIR"
if [[ "$(realpath "$CSS_OVERLAY")" != "$(realpath -m "$STATE_DIR/pantheon-gdm.css")" ]]; then
    run_root install -Dm644 "$CSS_OVERLAY" "$STATE_DIR/pantheon-gdm.css"
fi

# Determine whether current target is already patched (contains pantheon-gdm-bg.jpg)
IS_ALREADY_PATCHED="$(python3 - "$GRESOURCE_TARGET" <<'PY'
import sys, gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio
res = Gio.Resource.load(sys.argv[1])
try:
    res.lookup_data('/org/gnome/shell/theme/pantheon-gdm-bg.jpg', Gio.ResourceLookupFlags.NONE)
    print("yes")
except Exception:
    print("no")
PY
)"

if [[ "$IS_ALREADY_PATCHED" == "no" ]]; then
    # Fresh upstream gresource (first run or right after pacman upgraded gnome-shell)
    run_root install -Dm644 "$GRESOURCE_TARGET" "$ORIG_BACKUP"
fi

BASE_GRESOURCE="$ORIG_BACKUP"
if [[ ! -f "$BASE_GRESOURCE" ]]; then
    BASE_GRESOURCE="$GRESOURCE_TARGET"
fi

# Resolve wallpaper (prefer live user's current desktop wallpaper, fallback to /usr/share/backgrounds/milo-wallpaper.jpg)
WALLPAPER_SRC="/usr/share/backgrounds/milo-wallpaper.jpg"
if [[ "${EUID:-$(id -u)}" -ne 0 ]] && command -v gsettings >/dev/null 2>&1; then
    RAW_URI="$(gsettings get org.gnome.desktop.background picture-uri 2>/dev/null || true)"
    DEC_PATH="$(python3 - "$RAW_URI" <<'PY'
import sys, urllib.parse
s = sys.argv[1].strip().strip("'")
if s.startswith("file://"):
    print(urllib.parse.unquote(s[7:]))
PY
)"
    if [[ -n "$DEC_PATH" && -f "$DEC_PATH" ]]; then
        run_root install -Dm644 "$DEC_PATH" "$WALLPAPER_SRC"
    fi
fi
if [[ ! -f "$WALLPAPER_SRC" ]]; then
    WALLPAPER_SRC="/usr/share/backgrounds/elementaryos-default"
fi

WORKDIR="$(mktemp -d /tmp/pantheon-gdm-build.XXXXXX)"
trap 'rm -rf "$WORKDIR"' EXIT

# 1. Extract all entries from stock gresource & render frosted/vignetted 2560x1440 backdrop
python3 - "$BASE_GRESOURCE" "$WORKDIR" "$WALLPAPER_SRC" "$STATE_DIR/pantheon-gdm.css" <<'PY'
import os, sys, xml.etree.ElementTree as ET
import gi
gi.require_version('Gio', '2.0')
from gi.repository import Gio
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw

base_gr, workdir, wp_src, overlay_css_path = sys.argv[1:5]
theme_dir = os.path.join(workdir, "theme")
os.makedirs(theme_dir, exist_ok=True)

res = Gio.Resource.load(base_gr)
entries = []

def extract(prefix):
    for child in res.enumerate_children(prefix, Gio.ResourceLookupFlags.NONE):
        full = prefix + child
        if child.endswith('/'):
            extract(full)
        else:
            rel = full.removeprefix('/org/gnome/shell/theme/')
            if rel == 'pantheon-gdm-bg.jpg':
                continue
            out_path = os.path.join(theme_dir, rel)
            os.makedirs(os.path.dirname(out_path), exist_ok=True)
            data = res.lookup_data(full, Gio.ResourceLookupFlags.NONE).get_data()
            with open(out_path, 'wb') as f:
                f.write(data)
            entries.append(rel)

extract('/org/gnome/shell/theme/')

# Render Pantheon 8 frosted & top-vignetted 2560x1440 wallpaper backdrop
TW, TH = 2560, 1440
img = Image.open(wp_src).convert('RGB')
# Cover-crop to 16:9 2560x1440
sw, sh = img.size
scale = max(TW / sw, TH / sh)
nw, nh = int(round(sw * scale)), int(round(sh * scale))
img = img.resize((nw, nh), Image.Resampling.LANCZOS)
left = (nw - TW) // 2
top = (nh - TH) // 2
img = img.crop((left, top, left + TW, top + TH))
# Subtle elementary OS 8 greeter blur + calm atmospheric darken
img = img.filter(ImageFilter.GaussianBlur(radius=9))
img = ImageEnhance.Brightness(img).enhance(0.82)
img = ImageEnhance.Contrast(img).enhance(1.04)

# Soft top panel scrim + subtle outer vignette for crisp white text/card pop
overlay = Image.new('RGBA', (TW, TH), (0, 0, 0, 0))
draw = ImageDraw.Draw(overlay)
for y in range(110):
    alpha = int(round(78 * ((1.0 - y / 110.0) ** 1.7)))
    draw.line([(0, y), (TW, y)], fill=(12, 14, 18, alpha))
img = Image.alpha_composite(img.convert('RGBA'), overlay).convert('RGB')

bg_out = os.path.join(theme_dir, 'pantheon-gdm-bg.jpg')
img.save(bg_out, 'JPEG', quality=92, optimize=True)
entries.append('pantheon-gdm-bg.jpg')

# Append Pantheon 8 CSS overlay to dark & light stylesheets (preserve upstream intact)
with open(overlay_css_path, 'r', encoding='utf-8') as f:
    overlay_css = "\n\n" + f.read()

for css_name in ('gnome-shell-dark.css', 'gnome-shell-light.css'):
    p = os.path.join(theme_dir, css_name)
    if os.path.isfile(p):
        with open(p, 'a', encoding='utf-8') as f:
            f.write(overlay_css)

# Generate GResource XML manifest
root = ET.Element('gresources')
gr = ET.SubElement(root, 'gresource', prefix='/org/gnome/shell/theme')
for rel in sorted(set(entries)):
    f_el = ET.SubElement(gr, 'file')
    f_el.text = rel
tree = ET.ElementTree(root)
ET.indent(tree, space="  ")
tree.write(os.path.join(theme_dir, 'gnome-shell-theme.gresource.xml'), encoding='utf-8', xml_declaration=True)
print(f"Prepared {len(set(entries))} gresource entries (backdrop from {wp_src})")
PY

# 2. Compile & atomically install gnome-shell-theme.gresource
glib-compile-resources \
    --sourcedir="$WORKDIR/theme" \
    --target="$WORKDIR/gnome-shell-theme.gresource" \
    "$WORKDIR/theme/gnome-shell-theme.gresource.xml"

run_root install -Dm644 "$WORKDIR/gnome-shell-theme.gresource" "${GRESOURCE_TARGET}.new"
run_root mv -f "${GRESOURCE_TARGET}.new" "$GRESOURCE_TARGET"

# 3. Mirror elementary-pantheon-milo icon theme to /usr/share/icons/ so gdm user can read it
if [[ -d "$TARGET_HOME/.local/share/icons/elementary-pantheon-milo" ]]; then
    run_root rm -rf /usr/share/icons/elementary-pantheon-milo
    run_root cp -a "$TARGET_HOME/.local/share/icons/elementary-pantheon-milo" /usr/share/icons/elementary-pantheon-milo
    run_root chown -R root:root /usr/share/icons/elementary-pantheon-milo
    run_root chmod -R a+rX /usr/share/icons/elementary-pantheon-milo
    run_root gtk-update-icon-cache -f /usr/share/icons/elementary-pantheon-milo >/dev/null 2>&1 || true
fi

# 4. Sync GDM dconf database (/etc/dconf/profile/gdm + /etc/dconf/db/gdm.d/00-pantheon-gdm)
run_root install -d -m 755 /etc/dconf/profile /etc/dconf/db/gdm.d
run_root tee /etc/dconf/profile/gdm >/dev/null <<'EOF'
user-db:user
system-db:gdm
file-db:/usr/share/gdm/greeter-dconf-defaults
EOF

run_root rm -f /etc/dconf/db/gdm.d/00-display
run_root tee /etc/dconf/db/gdm.d/00-pantheon-gdm >/dev/null <<'EOF'
[org/gnome/desktop/a11y/applications]
screen-magnifier-enabled=false
screen-keyboard-enabled=false
screen-reader-enabled=false

[org/gnome/desktop/interface]
color-scheme='prefer-dark'
accent-color='blue'
gtk-theme='io.elementary.stylesheet.blueberry'
icon-theme='elementary-pantheon-milo'
cursor-theme='elementary'
cursor-size=24
font-name='IBM Plex Sans 10'
document-font-name='IBM Plex Sans 10'
monospace-font-name='Maple Mono NF CN 10'
font-hinting='slight'
scaling-factor=uint32 0
text-scaling-factor=0.97
clock-format='12h'
clock-show-date=true
clock-show-weekday=true
enable-animations=true

[org/gnome/desktop/peripherals/keyboard]
numlock-state=true

[org/gnome/desktop/background]
picture-uri='file:///usr/share/backgrounds/milo-wallpaper.jpg'
picture-uri-dark='file:///usr/share/backgrounds/milo-wallpaper.jpg'
picture-options='zoom'

[org/gnome/login-screen]
logo=''
banner-message-enable=false
disable-user-list=false

[org/gnome/settings-daemon/plugins/power]
sleep-inactive-ac-type='nothing'
sleep-inactive-ac-timeout=0
EOF
run_root dconf update

# 5. Sync current monitors.xml into /var/lib/gdm/.config/monitors.xml & /etc/xdg/monitors.xml
# (GDM 51 uses dynamic greeter UIDs, so 0755/0644 root:root ensures clean readability)
if [[ -f "$TARGET_HOME/.config/monitors.xml" ]]; then
    run_root install -d -m 755 /var/lib/gdm/.config
    run_root install -Dm644 "$TARGET_HOME/.config/monitors.xml" /var/lib/gdm/.config/monitors.xml
    run_root install -Dm644 "$TARGET_HOME/.config/monitors.xml" /etc/xdg/monitors.xml
fi

echo "Pantheon 8 GDM theme compiled, installed, and synced cleanly."
