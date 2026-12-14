# pantheon-plus

> **Unified, distro-agnostic enhancement suite for elementary OS Pantheon 8 (Wayland / Gala / Wingpanel)** — supporting **Arch Linux / CachyOS** (`pacman`, Mutter 51+) and **Debian / Ubuntu / elementary OS** (`apt`, multiarch, Mutter 14–18).
>
> **Pantheon 8 (Wayland / Gala / Wingpanel) 全栈增强套件** —— 统一整合 Gala / Wingpanel 补丁、原生 GPU 圆角与纯 Wayland 输入法候选框插件、原生 GTK4 系统托盘与自然中文时间栏、剪贴板/截图贴图工具、半拟物图标扩展包、Fcitx5 亮暗主题与 XWayland 缩放修复，以及可复现的桌面设置脚本，支持 **Arch / CachyOS** 与 **Debian / Ubuntu** 双平台自动适配部署。

---

## Showcase / 视觉预览

| Icons (`elementary-pantheon-milo`) | Pure-Wayland IME (`gala-kimpanel`) |
| :---: | :---: |
| ![Icons Showcase](assets/icons-showcase.png) | ![gala-kimpanel preview](assets/gala-kimpanel-preview.png) |

| Uniform GPU Rounded Corners (`gala-rounded-corners`) | Pantheon Plus Control Center (`pantheon-plus`) |
| :---: | :---: |
| ![gala-rounded-corners preview](assets/gala-rounded-corners-preview.png) | ![pantheon-plus GUI preview](assets/pantheon-plus-gui-preview.png) |

---

## What's Included / 核心模块

### 1. Native Gala & Wingpanel Plugins (`plugins/`)
- **`plugins/gala-rounded-corners`**: v5 uniform GPU shader plugin (`Clutter.ShaderEffect`) enforcing anti-aliased rounded corners across GTK, Electron, Firefox, Qt, and XWayland windows + Overview rounded previews, with `1.25×` fractional HiDPI zero-blur sampling, radial live shadow remapping, and automatic detachment on fullscreen apps so 200Hz Direct Scanout stays intact.
- **`plugins/gala-kimpanel`**: Pure-Wayland native Fcitx5 `kimpanel` candidate popup rendered directly on Gala's `wm.ui_group` (`Clutter.Actor` + `PangoCairo`), fractional HiDPI crisp text, elementary Blueberry Light/Dark adaptive styling, plus a built-in `StatusNotifierItem` + `dbusmenu` `TrayBridge` for `wingpanel-tray`.
- **`plugins/wingpanel-tray`**: Native GTK4 / `libwingpanel` StatusNotifierItem & AppIndicator system tray plugin (`libtray.so`) with built-in `StatusNotifierWatcher`, HiDPI `IconPixmap` rendering, left-click direct window wake (even for Electron/AppIndicator apps), and right-click native Wingpanel popover `dbusmenu` support (Steam, QQ, WeChat, Discord, Fcitx5, Sunshine).
- **`plugins/wingpanel-datetime-zh`**: Natural Simplified Chinese date & time formatting (`12月13日, 周日 4:20 凌晨`) with automated upgrade protection (**pacman hook** on Arch/CachyOS, **`dpkg-divert`** on Debian/Ubuntu) and unit verification (`verify-format.py`).

### 2. Upgrade-Safe Desktop Patches (`patches/`)
All patches install exclusively into `/usr/local/{bin,lib}` and `~/.config/systemd/user/*.d/`, never overwriting package-manager binaries:
- **`patches/gala/`** (4 patches + `fix-overview-switch.conf` + `build-gala-patched.sh`):
  - `gala-multitaskingview-mid-animation-restack.patch`: Fixes window snap-back when switching windows mid-animation in Overview.
  - `gala-mru-unmapped-and-local-plugins.patch`: Prevents 1-frame fullscreen panel/dock flash + loads `/usr/local/lib/gala/plugins` overrides ahead of system plugins.
  - `gala-windowswitcher-clean-concentric-xfce-preview.patch`: Clean concentric 16px/8px recessed frosted Alt+Tab switcher with 3D raised selected tile and hollow double-rim window outline preview.
  - `gala-icon-respect-user-theme.patch`: Makes `Gala.Icon` follow `org.gnome.desktop.interface icon-theme` with live reload.
- **`patches/dock/`** (`pantheon-dock-tray-wake-and-shift-new-instance.patch` + `pantheon-dock-workspace-right-click-delete.patch` + `build-dock-patched.sh`):
  - Connects `io.elementary.dock` to `org.kde.StatusNotifierWatcher` so left-clicking a tray-resident app (QQ, WeChat, Discord, Steam, etc.) wakes its existing window instead of spawning duplicates, while `Shift+Left-Click` / Middle-Click / Right-Click "打开新实例" launches a new instance, and preserves the Dock running indicator dot for tray apps.
  - Adds right-click virtual workspace deletion on the Dock (`dock_workspace_right_click_delete=true`), automatically migrating all non-sticky windows (including hidden ones) to an adjacent workspace so Gala/Mutter dynamic workspaces cleanly removes the emptied workspace.
- **`patches/wingpanel/`** (3 patches + `build-wingpanel-patched.sh` + `build-wingpanel-interface-patched.sh`):
  - `wingpanel-respect-icon-theme.patch`: Makes Applications Menu & indicators respect custom user icon themes.
  - `wingpanel-wayland-popover-focus.patch`: Fixes `Super+Space` Wayland `xdg_popup.grab` dismissal and `:backdrop` dimmed icons.
  - `wingpanel-interface-no-fullscreen-flash.patch`: Eliminates fullscreen top-panel flash in `libwingpanel-interface.so`.
- **`patches/notifications/`** (`pantheon-notifications-libnotify-image-path.patch`): Fixes blank Volume/Mic OSD icons under `libnotify >= 0.8.8` (`hints["image-path"]`).
- **`patches/portal-no-flash/`** (`build-no-flash-portal.sh` + `no-flash.conf`): Disables Gala's blinding white full-screen screenshot flash (`flash = false`).

### 3. Native Wayland Productivity Apps (`apps/`)
- **`apps/pantheon-plus-gui`**: Native elementary OS 8 / Granite 7 style GTK4 Control Center (`pantheon-plus`) for live monitoring and toggling all Pantheon Plus plugins, rounded corners, Dock/tray behavior, Wingpanel CSS, input method, clipboard service, icon theme, fonts, and idle screen-off.
- **`apps/pantheon-clip`**: Event-driven 0%-idle-CPU clipboard history daemon (`pantheon-clip-daemon` + `pantheon-clip.service`) and native GTK4 `Super+V` floating card (`pantheon-clip-ui`) supporting text, images, search, pinning, and privacy hints.
- **`apps/pantheon-snip`**: Multi-monitor HiDPI Snipaste-style screenshot & annotation overlay (`pantheon-snip`), frameless floating pin-to-screen viewer (`pantheon-pin`), and `satty/config.toml`.

### 4. Input Method Stack (`input/`)
- **`input/fcitx5-xwayland-scale`**: Upgrade-safe Fcitx5 C++20 module addon (`libibusxwaylandscale.so`) fixing `fcitx/fcitx5#1711` cursor offsets under fractional scaling while preserving sharp 2× XWayland HiDPI rendering.
- **`input/fcitx5-config`**: `classicui.conf` and `quickphrase.conf` (frees `Super+~` for New Workspace).
- **`input/fcitx5-themes`**: `elementary-pantheon` (Light) and `elementary-pantheon-dark` (Dark) SVG themes.

### 5. Theme, Typography & Settings (`theme/`)
- **`theme/icons/elementary-pantheon-milo`**: 25 semi-skeuomorphic Pantheon 8 SVG third-party app icons with verbatim ground shadow, full HiDPI symlinks, plus `tools/pantheon_tile_base.svg` & `tools/pantheon_standardize.py`.
- **`theme/gtk-3.0/gtk.css`** & **`theme/gtk-4.0/gtk.css`**: GTK 4.24+ Wingpanel spinner icon fixes (Bluetooth / Night Light / Mic) and `:backdrop` safeguards.
- **`theme/fontconfig/fonts.conf`**: `IBM Plex Sans SC` + `Maple Mono NF CN` + `BlexMono Nerd Font` + `Noto Color Emoji`.
- **`theme/apply-pantheon-settings.sh`**: Reproducible Pantheon 8 `gsettings` (fonts, icon theme, 5-minute `idle-delay`, single-tap `Super` Overview, primary-only workspaces, `Super+1..9` workspaces, `Super+F1..F9` dock, `Super+~` new workspace, and custom shortcuts).

---

## Quick Start / 快速安装

```bash
git clone https://github.com/lolo-desu/pantheon-plus.git
cd pantheon-plus

# Preview distro/ABI detection & all actions without modifying anything
./install.sh --dry-run --all

# Install build & runtime dependencies (auto-selects apt or pacman)
./install.sh --deps-only

# Install everything (or pick any subset of modules)
./install.sh --all
```

### Modular Flags / 按模块安装

```bash
./install.sh --theme --apps --settings   # User-level theme, apps, and gsettings (no sudo)
./install.sh --input                     # Fcitx5 configs, themes, and ibusxwaylandscale addon
./install.sh --plugins                   # gala-rounded-corners, gala-kimpanel, wingpanel-tray, wingpanel-datetime-zh
./install.sh --patches                   # Patched Gala, Wingpanel, Notifications, and Portal No-Flash
```

> **Debian Trixie / Sid / elementary OS users**: See the full step-by-step guide in [`docs/debian-deployment.md`](docs/debian-deployment.md).

---

## Cross-Distro Portability (`lib/distro.sh`)

| Capability | Arch Linux / CachyOS | Debian Trixie / Sid / elementary OS |
| :--- | :--- | :--- |
| **Package Manager** | `pacman` | `apt` / `dpkg-query` |
| **Library Path** | `/usr/lib` | `/usr/lib/<multiarch>` (auto-detected via `dpkg-architecture`) |
| **Mutter API Detection** | `libmutter-51` (bundled VAPI fallback + Mutter-51 patch) | `libmutter-14..18` (system VAPIs, direct build, skips Arch Mutter-51 patch) |
| **Wingpanel Indicators Dir** | `/usr/lib/wingpanel-9` (`pkg-config`) | `/usr/lib/<multiarch>/wingpanel*` (`pkg-config`) |
| **`wingpanel-datetime-zh` Protection** | `/etc/pacman.d/hooks/90-wingpanel-datetime-zh.hook` | `dpkg-divert --local --rename --add` |
| **Fcitx5 Addon Path** | `/usr/local/lib/fcitx5:/usr/lib/fcitx5` | `/usr/local/lib/fcitx5:/usr/lib/<multiarch>/fcitx5` |

---

## Repository Structure / 目录结构

```text
pantheon-plus/
├── LICENSE
├── .gitignore
├── README.md
├── install.sh                         # Unified modular installer (Arch/CachyOS & Debian/Ubuntu)
├── lib/
│   └── distro.sh                      # Distro, multiarch, Mutter, Wingpanel & Fcitx5 ABI detection
├── assets/                            # Showcase & preview images
├── patches/
│   ├── gala/                          # 4 Gala patches + build-gala-patched.sh + fix-overview-switch.conf
│   ├── dock/                          # Dock tray-wake + right-click workspace delete patches + build script
│   ├── wingpanel/                     # 3 Wingpanel patches + build scripts
│   ├── notifications/                 # libnotify image-path OSD icon patch + build script
│   └── portal-no-flash/               # No-flash portal patch + no-flash.conf + README
├── plugins/
│   ├── gala-rounded-corners/          # Uniform rounded corners + Overview GPU shader plugin
│   ├── gala-kimpanel/                 # Pure-Wayland Fcitx5 candidate popup + TrayBridge plugin
│   ├── wingpanel-tray/                # Native GTK4 StatusNotifierItem system tray plugin
│   └── wingpanel-datetime-zh/         # Natural Simplified Chinese datetime plugin (pacman hook & dpkg-divert)
├── apps/
│   ├── pantheon-clip/                 # pantheon-clip-daemon, pantheon-clip-ui, pantheon-clip.service
│   └── pantheon-snip/                 # pantheon-snip, pantheon-pin, satty/config.toml
├── input/
│   ├── fcitx5-xwayland-scale/         # ibusxwaylandscale C++20 addon + distro-agnostic build script
│   ├── fcitx5-config/                 # classicui.conf, quickphrase.conf
│   └── fcitx5-themes/                 # elementary-pantheon & elementary-pantheon-dark
├── theme/
│   ├── icons/                         # elementary-pantheon-milo + tools/{pantheon_tile_base.svg,pantheon_standardize.py}
│   ├── gtk-3.0/gtk.css
│   ├── gtk-4.0/gtk.css
│   ├── fontconfig/fonts.conf
│   └── apply-pantheon-settings.sh     # Distro-agnostic Pantheon 8 gsettings
└── docs/
    └── debian-deployment.md           # Complete Debian Trixie / Sid / elementary OS deployment guide
```

---

## Keyboard Shortcuts (`theme/apply-pantheon-settings.sh`)

| Shortcut | Action |
| :--- | :--- |
| `Super` (tap) | Multitasking Overview |
| `Super + Space` | Applications Menu |
| `Super + Q` / `Alt + F4` | Close Window |
| `Super + W` / `Super + E` | Web Browser / Files |
| `Super + T` / `Super + Enter` | Terminal (`io.elementary.terminal`) |
| `Super + V` | Clipboard Manager (`pantheon-clip-ui`) |
| `Super + Shift + S` | Snipaste Screenshot (`pantheon-snip`) |
| `Super + 1..9` | Switch Virtual Workspaces 1–9 |
| `Super + F1..F9` | Launch / Switch Dock Apps 1–9 |
| `Super + ~` (`grave`) | New Workspace (trailing dynamic workspace) |

---

## License

[MIT](LICENSE) © 2026 [lolo-desu](https://github.com/lolo-desu) *(Note: Gala plugins `gala-rounded-corners` and `gala-kimpanel` are GPL-3.0-or-later to match Gala/Mutter).*
