# Deploying Pantheon 8 + `pantheon-plus` on Debian (Trixie / Sid / elementary OS 8)

This guide explains how to deploy **elementary OS Pantheon 8 (Wayland / Gala / Wingpanel)** together with the full **`pantheon-plus`** enhancement suite on **Debian Trixie (13)**, **Debian Sid (Unstable)**, or **elementary OS 8 (Ubuntu 24.04 LTS base)**.

---

## 1. Installing the Pantheon 8 Desktop Environment

### Option A: Debian Trixie / Sid via the Pantheon Debian Repository (`gandalfn` / elementary packaging) or Source Builds

Debian's official archive carries core GTK4/Mutter/Granite dependencies, while the Pantheon 8 shell packages (`gala`, `wingpanel`, `io.elementary.dock`, `elementary-icon-theme`, `elementary-stylesheet`, `wingpanel-indicator-*`, `xdg-desktop-portal-pantheon`) are provided either by:

1. **elementary OS 8 / Ubuntu 24.04+**: Pantheon 8 is pre-installed (or available from the `elementary-os/stable` / `elementary-os/daily` PPAs).
2. **Debian Trixie / Sid**: Add the Pantheon Debian APT repository (e.g. `pantheon-debian-repos` for Trixie/Sid) or build `gala` + `wingpanel` + `dock` against Debian's native `libmutter-14` / `15` / `16` / `17` packages.

Install the base Pantheon desktop session and indicators:

```bash
sudo apt update
sudo apt install -y \
  gala wingpanel io.elementary.dock \
  wingpanel-indicator-applications \
  wingpanel-indicator-datetime \
  wingpanel-indicator-network \
  wingpanel-indicator-sound \
  wingpanel-indicator-bluetooth \
  wingpanel-indicator-power \
  wingpanel-indicator-session \
  wingpanel-indicator-nightlight \
  wingpanel-indicator-notifications \
  xdg-desktop-portal-pantheon \
  elementary-icon-theme elementary-stylesheet \
  io.elementary.terminal io.elementary.files
```

> **Multiarch Note**: On Debian/Ubuntu (`amd64`), system libraries live under `/usr/lib/x86_64-linux-gnu` rather than `/usr/lib`. `pantheon-plus` detects this automatically via `lib/distro.sh` (`dpkg-architecture -qDEB_HOST_MULTIARCH` and `pkg-config`).

---

## 2. Installing Build & Runtime Dependencies

Clone `pantheon-plus` and run the built-in dependency installer:

```bash
git clone https://github.com/lolo-desu/pantheon-plus.git
cd pantheon-plus

# Inspect detected distro, multiarch libdir, Mutter API, Wingpanel indicatorsdir, and Fcitx5 addon dir:
./install.sh --dry-run --all

# Install required apt build & runtime packages:
./install.sh --deps-only
```

For reference, `--deps-only` installs:

- **Build toolchain**: `git`, `meson`, `ninja-build`, `valac`, `build-essential`, `pkg-config`, `patch`
- **Pantheon & Mutter dev headers**: `libgtk-4-dev`, `libgranite-7-dev`, `libwingpanel-dev`, `libgala-dev`, `libgee-0.8-dev`, `libcairo2-dev`, `libpango1.0-dev`, `libgdk-pixbuf-2.0-dev`
  - Also install the Mutter dev package matching your Debian release:
    - Debian Trixie: `sudo apt install -y libmutter-15-dev` (or `libmutter-14-dev` / `libmutter-16-dev` — check with `apt-cache search '^libmutter-[0-9]+-dev$'`)
    - Debian Sid: `sudo apt install -y libmutter-16-dev` or `libmutter-17-dev`
- **Fcitx5 & Wayland/XCB**: `fcitx5`, `fcitx5-rime`, `libfcitx5core-dev`, `libfcitx5utils-dev`, `libxcb1-dev`, `libxcb-randr0-dev`, `libwayland-dev`, `wayland-protocols`
- **Python GTK4 & Clipboard/Screenshot runtime**: `python3`, `python3-gi`, `python3-cairo`, `python3-pil`, `python3-xlib`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`, `gir1.2-pango-1.0`, `wl-clipboard`, `xclip`, `libnotify-bin`
- **Optional**: `satty` (install via `apt` if available in Trixie/Sid/backports, or build with `cargo install satty`)

---

## 3. Installing Fonts (`IBM Plex Sans SC` & `Maple Mono NF CN`)

`theme/fontconfig/fonts.conf` pairs **IBM Plex Sans / IBM Plex Sans SC** for UI/Chinese rendering with **Maple Mono NF CN** for monospace/terminals.

```bash
# Base packages from Debian repos
sudo apt install -y fonts-ibm-plex fonts-noto-cjk fonts-noto-color-emoji

# Download IBM Plex Sans SC & Maple Mono NF CN into ~/.local/share/fonts/
mkdir -p ~/.local/share/fonts/ibm-plex-sans-sc ~/.local/share/fonts/maple-mono-nf-cn

# 1. IBM Plex Sans SC (https://github.com/IBM/plex/releases)
#    Extract the OTF/TTF files into ~/.local/share/fonts/ibm-plex-sans-sc/

# 2. Maple Mono NF CN (https://github.com/subframe7536/maple-font/releases)
#    Extract MapleMono-NF-CN-*.ttf into ~/.local/share/fonts/maple-mono-nf-cn/

fc-cache -fv
```

Verify font matching after installing `theme/fontconfig/fonts.conf`:

```bash
fc-match "IBM Plex Sans"
fc-match "sans-serif:lang=zh-cn"
fc-match "monospace"
```

---

## 4. Building Plugins & Patches Against Debian's Mutter API

### Automatic Mutter API & VAPI Detection

Unlike Arch/CachyOS (which runs bleeding-edge `libmutter-51` and needs bundled Mutter-51 VAPIs + Arch compatibility patches), **Debian Trixie/Sid ships standard Mutter 14–17**:

- **`plugins/gala-rounded-corners` & `plugins/gala-kimpanel`**:
  - `meson.build` automatically probes `libmutter-{51,18,17,16,15,14,13,12}` via `pkg-config` (or override explicitly with `-Dmutter_api=16`).
  - Automatically prefers system-installed VAPIs under `/usr/share/vala/vapi/` and dynamically computes `install_rpath` from `gala`'s `libdir` and `libmutter-N`'s `typelibdir` (e.g. `/usr/lib/x86_64-linux-gnu/mutter-16`).
- **`patches/gala/build-gala-patched.sh` & `patches/wingpanel/build-wingpanel-*.sh`**:
  - Auto-detect the installed Debian package version via `dpkg-query` (overridable via `--version <TAG>` or `UPSTREAM_TAG=<TAG>`).
  - Automatically **skip** Arch's Mutter-51 patches whenever `MUTTER_API < 51`, building cleanly against Debian's native Mutter and multiarch `--libdir=lib/x86_64-linux-gnu`.
  - Install patched binaries to `/usr/local/bin/` and plugins to `/usr/local/lib/gala/plugins/` so `apt upgrade` never overwrites them.

### Recommended Staged Deployment

```bash
# 1. User-level theme, apps, and gsettings (no sudo needed)
./install.sh --theme --apps --settings

# 2. Fcitx5 configs, themes, and XWayland fractional-scale addon
./install.sh --input

# 3. Native Gala & Wingpanel plugins
./install.sh --plugins

# 4. Patched Gala, Wingpanel, Notifications, and No-Flash Portal
./install.sh --patches
```

Or run everything in one command:

```bash
./install.sh --all
```

---

## 5. `dpkg-divert` Protection for `wingpanel-datetime-zh`

On Debian/Ubuntu, Wingpanel loads system indicators directly from `/usr/lib/x86_64-linux-gnu/wingpanel` (or `wingpanel-9`). To keep our Simplified Chinese `libdatetime.so` intact across `apt upgrade`, `plugins/wingpanel-datetime-zh/build-and-install.sh` automatically registers a **`dpkg-divert`**:

```bash
sudo dpkg-divert --local --rename --add /usr/lib/x86_64-linux-gnu/wingpanel/libdatetime.so
```

- Upstream Debian updates are transparently unpacked to `libdatetime.so.distrib` without touching our custom `libdatetime.so`.
- To inspect the active diversion:
  ```bash
  dpkg-divert --list '*libdatetime.so'
  ```
- To revert cleanly to Debian's stock datetime indicator at any time:
  ```bash
  ./plugins/wingpanel-datetime-zh/uninstall.sh
  ```
  This removes the patched binary and runs `dpkg-divert --local --rename --remove`, restoring `libdatetime.so.distrib` back to `libdatetime.so`.

---

## 6. Post-Login Verification Checklist

Log out and log back into **Pantheon (Wayland)** so the user systemd drop-in starts `/usr/local/bin/gala`, then verify:

```bash
# 1. Confirm patched Gala & local libgala.so.0 are running
ps -ef | grep -E 'gala|wingpanel'
ls -l /usr/local/bin/gala /usr/local/lib/gala/libgala.so.0 /usr/local/lib/gala/plugins/

# 2. Confirm systemd user services & drop-ins
systemctl --user status pantheon-clip.service
systemctl --user cat io.elementary.gala@wayland.service
systemctl --user cat xdg-desktop-portal-pantheon.service

# 3. Confirm Fcitx5 local addon path includes Debian multiarch dir
cat ~/.config/environment.d/20-fcitx5-local-addons.conf

# 4. Confirm icon theme, fonts, shortcuts, and 5m idle delay
gsettings get org.gnome.desktop.interface icon-theme
gsettings get org.gnome.desktop.session idle-delay
gsettings get org.gnome.mutter workspaces-only-on-primary
```

Test interactively:
- Press **`Super`** (single tap) -> Multitasking Overview; click another window mid-animation (no snap-back).
- Press **`Super + Space`** -> Applications Menu opens reliably with `elementary-pantheon-milo` icons (no gray `:backdrop` dimming).
- Press **`Super + V`** -> `pantheon-clip-ui` floating clipboard history.
- Press **`Super + Shift + S`** -> `pantheon-snip` screenshot overlay with zero white screen flash.
- Check top bar -> Natural Chinese date/time (e.g. `12月13日, 周日 4:20 凌晨`) + right-side SNI system tray icons (`wingpanel-tray`).
- Type Chinese in a native Wayland app -> Crisp fractional-HiDPI `gala-kimpanel` candidate popup directly on the Gala stage.
