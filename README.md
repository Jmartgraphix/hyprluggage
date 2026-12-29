# HyprLuggage

<div align="center">

<img src="assets/luggage_open.png" alt="Luggage" width="300"/>

**Magical, Multi-Legged Hyprland Setup**

**(Made of Sapient Pearwood)**
**(Fiercely Loyal to Your Dotfiles)**

<a href="#installation"><img src="https://img.shields.io/badge/Install-c4a7e7?style=for-the-badge&logoColor=1a1b26" alt="Install"/></a>&ensp;
<a href="#themes"><img src="https://img.shields.io/badge/Themes-f5a97f?style=for-the-badge&logoColor=1a1b26" alt="Themes"/></a>&ensp;
<a href="install/themes/README.md"><img src="https://img.shields.io/badge/Hyprluggage-f5c2e7?style=for-the-badge&logoColor=1a1b26" alt="Hyprluggage"/></a>&ensp;
<a href="#usage"><img src="https://img.shields.io/badge/Usage-7aa2f7?style=for-the-badge&logoColor=1a1b26" alt="Usage"/></a>&ensp;
<a href="#keybindings"><img src="https://img.shields.io/badge/Keybindings-9ece6a?style=for-the-badge&logoColor=1a1b26" alt="Keybindings"/></a>

[![Arch](https://img.shields.io/badge/Arch-1793D1?style=flat&logo=arch-linux&logoColor=white)](https://archlinux.org/)
[![CachyOS](https://img.shields.io/badge/CachyOS-00D9FF?style=flat&logo=arch-linux&logoColor=white)](https://www.cachyos.org/)
[![Hyprland](https://img.shields.io/badge/Hyprland-58E1FF?style=flat&logo=wayland&logoColor=white)](https://hyprland.org/)
[![MIT](https://img.shields.io/badge/MIT-9ece6a?style=flat)](LICENSE)

</div>

## Table of Contents

- [Features](#features)
- [Themes](#themes)
- [Requirements](#requirements)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Usage](#usage)
- [Updating Cursor](#updating-cursor)
- [Keybindings](#keybindings)
- [Components](#components)
- [Customization](#customization)
- [Structure](#structure)
- [Remote desktop (VNC)](#remote-desktop-vnc)
- [Troubleshooting](#troubleshooting)
- [Uninstallation](#uninstallation)
- [Credits](#credits)

---

## Features

- **One-command theming** — Switch entire desktop look with `hyprluggage switch`
- **Desktop & laptop profiles** — Installer chooses form factor; NVIDIA GPU overlay auto-detects on bare metal (skipped in VMs by default)
- **Dynamic colors** — Matugen extracts palette from any wallpaper
- **12 themes** — 11 handcrafted + 1 dynamic (Dark, cozy, and aesthetic)
- **Everything synced** — Terminal, bar, launcher, notifications, apps
- **Rofi menus** — App launcher, emoji picker, clipboard history, wallpaper selector, power profiles
- **Scratchpad** — Full-size overlay on the current workspace (`Super + S`)
- **Quake console** — Half-height drop-down on the current workspace (`Super + grave`)
- **Occupied workspaces** — Page Up/Down skips empty workspaces and can open a new one up to 10
- **Dual mode** — Vibe (animations + blur) or Focus (minimal + fast)
- **Music integration** — MPD + RMPC + Cava visualizer
- **Remote desktop** — wayvnc and Sunshine with Ctrl+Alt Super-key twins (Gatwy/noVNC and Moonlight)

<details>
<summary><b>Dual Mode System</b></summary>

Sometimes you want your desktop to look good. Other times you just need to get work done.

**Vibe Mode**

The default look — animations, blur, transparency, gaps. Makes everything feel smooth and polished.

**Focus Mode**

Strips it all down. No animations, minimal borders, transparency off. Just you and your work.

Toggle between them with `Super + Ctrl + Backspace`

</details>

---

## Themes

| | |
|:---:|:---:|
| ![Dynamic](assets/dynamic.png)**Dynamic** | ![Catppuccin](assets/catppuccin.png)**Catppuccin** |
| ![Coffee](assets/coffee.png)**Coffee** | ![Everforest](assets/everforest.png)**Everforest** |
| ![Gruvbox](assets/gruvbox.png)**Gruvbox** | ![Jade](assets/jade.png)**Jade** |
| ![Kanagawa](assets/kanagawa.png)**Kanagawa** | ![Monochrome](assets/monochrome.png)**Monochrome** |
| ![Nordic](assets/nordic.png)**Nordic** | ![Octarine](assets/octarine.png)**Octarine** |
| ![Rosé Pine](assets/rose-pine.png)**Rosé Pine** | ![Tokyo Night](assets/tokyo-night.png)**Tokyo Night** |

**Dynamic** - Colors generated from wallpaper using Matugen  
**Catppuccin** - Soothing pastel theme (Mocha variant)  
**Coffee** - Warm, earthy brown tones inspired by coffee  
**Everforest** - Green-based, warm-toned color scheme  
**Gruvbox** - Retro groove color scheme with warm, muted tones  
**Jade** - Cool, serene green palette with elegant tones  
**Kanagawa** - Inspired by Japanese woodblock prints, warm and artistic  
**Monochrome** - Minimalist black and white aesthetic  
**Nordic** - Cool, clean blue tones inspired by Nordic design  
**Octarine** - The eighth color of magic (fluorescent greenish-yellow purple) from Discworld  
**Rosé Pine** - Soft, muted rose and pine color scheme  
**Tokyo Night** - Dark theme with vibrant neon accents

Each theme includes multiple wallpapers and can be previewed using `hyprluggage tui` or `hyprluggage browse`.

---

## What's Included

HyprLuggage comes with a complete desktop environment setup:

**Rofi Menus** - Powerful launcher with multiple menus:
- App launcher (`Super + Space`, `Ctrl + Alt + Space` over VNC). Fuzzy app list with favorites, recent apps, and the Theme, Wallpaper, Power, Wifi, and Keyhints commands. Tab on the search row switches Google and DuckDuckGo. Enter focuses an open app; Shift+Return launches a new window. An expression such as `1 + 1` or `1 + 1 =` copies the result to the clipboard.
- Emoji picker (`Alt + .`)
- Clipboard history (`Alt + ,`). Enter copies the selected entry, Ctrl+Delete removes it, and Alt+Delete wipes the history. Over VNC, `Ctrl + Alt + K` keeps this bind (it does not use Super).
- Wallpaper selector (`Super + Alt + Space`)
- Power profiles (`Super + Ctrl + B`)
- Power menu (`Super + Escape`)

**Scratchpad** - A full-size special workspace over the current one (`Super + S`). Outer gaps are 48px and inner gaps are 16px. While it is open, the desktop behind it dims by 45%. That dimming is `dim_special`, so it also applies behind the Quake console, the same idea as Omarchy. The overlay slides down from the top. `Super + Alt + S` moves the focused window onto it and stays on the current workspace. `Super + Shift + 1–0` sends a window back to a numbered workspace. Over VNC: `Ctrl + Alt + S` toggles it, and `Ctrl + Alt + Shift + S` moves the window.

**Quake console** - A special workspace that drops over the current one (`Super + grave`). With no tiled windows, or one, it is a centered panel: half the usable height and twice as wide as it is tall. A second tiled window keeps that height and spans the full width. Floating windows are not part of that count. The size follows the monitor the console is open on. `Super + Shift + grave` moves the focused window onto it and stays put. Like the scratchpad, the desktop behind it dims while it is open. Over VNC use `Ctrl + Alt + [` (add Shift to move the window). Gatwy keeps Ctrl+Alt+grave for its side panel.

**Hyprlock** - Customizable lock screen with theme integration. Lock with `Super + Shift + L`.

**Neovim** - Pre-configured Neovim with theme integration. All themes include Neovim color schemes that sync automatically.

**Music Integration** - Complete music setup:
- **MPD** - Music Player Daemon for background playback
- **RMPC** - Terminal-based music player (`Alt + M`)
- **Cava** - Audio visualizer (`Super + Shift + C`)

**Notifications** - Mako notification daemon with theme-aware styling. Dismiss all with `Super + N`.

**Remote desktop** - wayvnc and Sunshine share the session; over VNC or Moonlight use **Ctrl+Alt** instead of Super. See [Remote desktop (VNC)](#remote-desktop-vnc).

---

## Requirements

- **Distribution:** CachyOS or Arch Linux (CachyOS preferred)
- **RAM:** At least 4GB (8GB recommended)
- **Storage:** ~5GB free space for packages and configs
- **Internet:** Required for installation
- **Access:** Root/sudo privileges
- **Display:** Wayland-compatible graphics

---

## Prerequisites

This setup works best on **CachyOS** or **Arch Linux**. While CachyOS is preferred, you can use either distribution.

### Installation Steps

1. **Bootloader and Filesystem**
   
   You can use whatever bootloader (GRUB, systemd-boot, rEFInd, etc.) and filesystem (ext4, btrfs, zfs, etc.) you prefer. HyprLuggage works with any combination.

2. **Choose "No Desktop"** during installation
   
   When installing CachyOS, select "No Desktop" from the desktop environment list. This ensures a clean base system without any desktop environment pre-configured.

   <img src="assets/cachy-no_desktop.jpg" alt="Desktop Selection" width="800"/>

3. **Uncheck "CachyOS shell configuration"** in the packages step
   
   In the packages selection screen, make sure to **uncheck** "CachyOS shell configuration" to prevent the installer from configuring your shell. This allows HyprLuggage to set up your shell configuration instead.

   <img src="assets/cachy-no_shell.jpg" alt="Package Selection" width="800"/>

4. **Install Git and Stow** after base system is finished installing
   
   Reboot your system and at the prompt install git and stow for package management and stowing dotfiles (*if not installed already*)

   ```bash
   sudo pacman -S git stow
   ```

---

## Installation

```bash
curl -fsSL https://raw.githubusercontent.com/Jmartgraphix/hyprluggage/master/boot.sh | bash
```

Or manually:

```bash
git clone https://github.com/Jmartgraphix/hyprluggage ~/hyprluggage
cd ~/hyprluggage && ./install.sh
```

### Themes Only

Want just the themes without the full setup? See [install/themes/README.md](install/themes/README.md)

### CI

PRs and pushes to `master` run **shellcheck**, **luacheck** (top-level Hyprland Lua), and a dry-run `stow -n` against a fake HOME.

### What Gets Installed

The installer will:

0. **Choose a hardware profile:**
   - **Desktop** or **Laptop** (battery presence is auto-detected as the default)
   - **GPU overlay** via `lspci` on bare metal (NVIDIA env applied when an NVIDIA display GPU is found; **skipped by default in VMs**)
   - Saved under `~/.local/state/hyprluggage/profile` and `gpu` (re-run can keep or change)

1. **Install core packages:**
   - Hyprland compositor and related tools (hypridle, hyprlock, hyprpicker)
   - Desktop components (Waybar, Rofi, Mako, awww, swayosd)
   - Browser (Brave)
   - Remote desktop (wayvnc) and SSH (openssh)
   - Firewall (ufw) with SSH, plus LocalSend, KDE Connect, and Steam Remote Play from the LAN. VNC is not opened.
   - Terminal emulators (Kitty, Ghostty, Alacritty; Kitty is the default Super+Return terminal)
   - Shell and tools (Fish, Starship, tmux)
   - File managers (Thunar, Yazi)
   - Editor (Neovim)
   - Music stack (MPD, RMPC, Cava)
   - Theme maker (Aether)
   - And many more utilities

2. **Install optional applications:**
   - Extra browsers (Firefox, Chromium, Zen)
   - Editors (VS Code, Zed, Obsidian)
   - Communication (Discord, Vesktop)
   - Coding agents (OpenCode, Herdr)
   - And other productivity apps
   - Cursor, if you say yes, from the official AppImage. Later updates are [Updating Cursor](#updating-cursor)

3. **Set up system services:**
   - MPD (music daemon)
   - Greetd (display manager; session via `hyprluggage-session`, which runs hw-ensure then Hyprland). The installer asks about autologin; desktop defaults to yes, laptop to the greeter. Autologin stores keyring secrets unencrypted. A password login unlocks an encrypted keyring with that password. Idle lock stays off.
   - `hyprluggage-session.target` — Waybar, Mako, swayosd, awww, clipboard helpers, polkit agent, KDE Connect, resident Quickshell shell (restart on crash; `WantedBy=graphical-session.target`)
   - wayvnc + clipboard bridge, and sunshine-mod-bridge when Sunshine is installed (user units)
   - sshd, only if you say yes. Password login is then turned off; use an SSH key. A non-interactive install leaves the service as it is.
   - ufw allow rules for SSH, and for LocalSend, KDE Connect, and Steam Remote Play from the connected LAN. Port 5900 is left to a source-limited Gatwy rule.
     - **Laptop:** UFW is enabled
     - **Desktop:** UFW stays inactive unless it was already active
   - **Laptop only:** logind lid ignore drop-in, `video` group, `power-profiles-daemon`, hypridle + battery notifications, hybrid lid close (suspend undocked / clamshell when docked)
   - **NVIDIA + laptop:** enable nvidia suspend/resume/hibernate units when present

4. **Deploy dotfiles:**
   - Symlink all configs to `~/.config/`
   - Write form-factor + GPU Hyprland stubs under `~/.local/state/hyprluggage/`
   - Set up desktop entries
   - Configure shell (Fish with Starship)

5. **Install theme system:**
   - Set up Hyprluggage theme manager
   - Install all 12 themes

### Hardware profiles

| Profile | Idle | Battery | Lid close | Firewall | Power |
|---------|------|---------|-----------|----------|-------|
| Desktop | hypridle killed on login | not started | no change | rules only (left inactive) | performance |
| Laptop | hypridle started | battery-notify | suspend or clamshell | UFW enabled | balanced on battery |

NVIDIA vs AMD/Intel is **independent** of desktop/laptop. On bare metal, an NVIDIA display GPU loads `~/.config/hypr/profiles/nvidia.lua`; AMD/Intel get an empty GPU stub. **Virtual machines** still use Desktop or Laptop — there is no separate VM profile — but NVIDIA is not auto-applied under a hypervisor (passthrough cards often break Hyprland/wayvnc). Opt in with `hyprluggage-hw-ensure set desktop nvidia`. wayvnc also skips `--gpu` when virt is detected. See [VNC.md](.config/hypr/VNC.md).

Re-check or recreate stubs anytime:

```bash
hyprluggage-hw-ensure detect
hyprluggage-hw-ensure ensure
hyprluggage-hw-ensure set laptop nvidia   # example
```

---

## Quick Start

After installation:

1. **Log out and log back in** (or reboot) to start Hyprland
2. **Choose your first theme:**
   ```bash
   hyprluggage switch
   ```
   Or press `Super + Shift + Space` for the interactive picker
3. **Explore keybindings:** Press `Super + K` to see all available shortcuts
4. **Customize:** Edit configs in `~/.config/` - they won't be overwritten
5. **Switch themes anytime:** Use `hyprluggage switch` or the TUI (`Super + I`). The TUI also has **Choose Shell** and **Choose Terminal** (Super+Return / tmux only; system menus stay on Kitty).

---

## Usage

### Theme Switching

```bash
hyprluggage switch          # interactive picker
hyprluggage switch rose-pine # direct switch
hyprluggage list            # show all themes
hyprluggage reload          # re-apply current
hyprluggage current         # show current theme
hyprluggage fix             # fix broken symlinks
hyprluggage doctor          # health report (read-only)
hyprluggage monitors save   # save host monitor layout to state
hyprluggage monitors path   # print host monitors-local.lua path
hyprluggage host            # host overlays map (scale, layout, audio)
hyprluggage update          # move to the latest v* release tag
hyprluggage update v3.0.0   # move to an explicit tag
hyprluggage rollback        # undo the last update (one step)
hyprluggage browse          # browse & import Omarchy themes
hyprluggage import <url>    # import theme from GitHub
hyprluggage tui             # interactive theme browser
hyprluggage remove <theme>  # delete a theme
hyprluggage uninstall       # delete themes, or remove theme config
hyprluggage help            # show help
```

Or press `Super + Shift + Space` for the theme picker.

### Experimental: Quickshell shell and pickers

`quickshell` is installed from `install/packages.sh`. A resident shell runs as `hyprluggage-shell.service` (started with the session). Theme and wallpaper pickers open inside it. Touch `~/.config/hyprluggage/shell.off` and log out to turn the resident shell off; everything then uses the older on-demand picker and rofi fallbacks. Before rolling back to a release before 3.6.0, run `systemctl --user stop hyprluggage-shell`.

`Super+Shift+Space`, its VNC twin `Ctrl+Alt+Shift+Y`, the Waybar palette icon, the launcher `theme` command, and `hyprluggage switch` with no name open the Quickshell theme switcher. `hypr-qs-theme` tries the resident shell first, then an on-demand picker, then rofi if `quickshell` is missing. Run the same shortcut or `hypr-qs-theme` again to close. `Super+Ctrl+Space` toggles Waybar.

`Super+Alt+Space`, its VNC twin `Ctrl+Alt+Shift+Space`, Waybar palette right-click, and the launcher `Wallpaper` command open the wallpaper picker. On a static theme it lists that theme's backgrounds first, then `~/Wallpapers`. On `dynamic` it lists only `~/Wallpapers`, and the badge says `Recolors desktop`; otherwise the badge says `Wallpaper only`. `hypr-qs-theme --dynamic` is an alias for the same picker. Opening a different picker mode replaces the one already open. `Super+Ctrl+Alt+Space` and Waybar palette middle-click pick a random wallpaper on any theme. On a static theme that includes the theme's own backgrounds. Colors regenerate only on `dynamic`. Use `hypr-qs-theme --on-demand` to force the old on-demand picker for debugging.

Keys: Left/Right or Tab, type to filter, Enter to apply, Esc to clear the filter or close. `h`/`l` move only while the filter is empty. The filter matches the shown name or file name, not the folder path. The filter accepts punctuation such as `(`, `)`, `_`, `.` and `/`.

Theme switches, reloads, and dynamic wallpaper changes write the color bridge file `~/.local/state/hyprluggage/quickshell-colors.json`.

### Updating Hyprluggage

Releases are git tags (`vMAJOR.MINOR.PATCH`), matching the CLI `VERSION`. `hyprluggage update` fetches tags, checks out the latest (or an explicit tag), records the previous commit for one-step undo, then refreshes core packages and stow — no interactive installer prompts. If `~/.config/uwsm` is already a real folder, that refresh moves it to `~/dotfiles-backup*/.config/uwsm` before linking the shared `~/.config/uwsm/env`. `~/.config/mako/config` is created by the theme hook, and `systemctl --user enable` links under `.config/systemd/user/*.wants/` are ignored. Matugen writes the dynamic theme colors under `themes/dynamic/`; those files are not tracked. Install and update copy any missing one from `themes/dynamic/baseline`.

```bash
hyprluggage update          # latest v* tag
hyprluggage rollback        # back to the previous ref
```

**Upgrading from v3.3.1 or older**

v3.3.2 stopped writing into tracked files. An install made before it has local changes that block `hyprluggage update`. Run this once:

```bash
cd ~/hyprluggage
git status --short
git checkout -- .config/fish/config.fish .config/mako/config   # only the ones listed as M or T
rm -f .config/systemd/user/mpd.service.d/override.conf        # untracked; v3.3.2+ ships the same file
hyprluggage update
hyprluggage reload
```

Do not delete any `*.wants` folders. They keep your services enabled.

Rolling back to v3.3.1 or older removes the mpd drop-in (`RuntimeDirectory=mpd`). Rerun the installer, or recreate it:

```bash
mkdir -p ~/.config/systemd/user/mpd.service.d
printf '[Service]\nRuntimeDirectory=mpd\n' > ~/.config/systemd/user/mpd.service.d/override.conf
systemctl --user daemon-reload && systemctl --user restart mpd
```

**Upgrading from v3.3.4 or older (dynamic theme)**

From v3.3.5 the dynamic theme's Matugen colors are no longer tracked. On an older install, `git status --short` may list files under `themes/dynamic/`, and `hyprluggage update` refuses. Restore them once, then update:

```bash
git -C ~/hyprluggage checkout -- themes/dynamic
hyprluggage update
```

This resets the dynamic colors to the shipped baseline. Re-apply your wallpaper to regenerate them: `Super + Alt + Space` (pick a wallpaper) or `Super + Ctrl + Alt + Space` (random). New colors stay out of git from now on.

An untracked `home/` folder in the repo (`?? home/` in `git status`) is Matugen output left by those older versions. Check that it holds only `themes/dynamic` files (`find ~/hyprluggage/home -type f | grep -v /themes/dynamic/` prints nothing), then delete `~/hyprluggage/home`, and `~/home` if it is a symlink into it.

`hyprluggage doctor` reports any missing dynamic theme file; `hyprluggage reload` copies it back from `themes/dynamic/baseline`.

To cut a release: bump `VERSION` in `install/themes/hyprluggage`, commit, then `git tag -a vX.Y.Z -m "…" && git push origin vX.Y.Z`. Tag before risky tree changes so rollback has a safe landing.

### Updating Cursor

The installer can download Cursor's official AppImage. It is not an Arch package. When Cursor asks you to update, quit it completely (File → Exit), then run:

```bash
update-cursor
```

That asks for your password, replaces `/opt/cursor.AppImage`, and refreshes the desktop entry. Open it again with `Super+C`.

### User AppImages

Hyprluggage installs a user AppImage itself. AppImageLauncher is not part of the setup.

```bash
hyprluggage appimage install ~/Downloads/SomeApp_1.0.AppImage
hyprluggage appimage update ~/Downloads/SomeApp_2.0.AppImage someapp
hyprluggage appimage list
hyprluggage appimage remove someapp
```

The file moves to `~/Applications`, `~/.local/bin/<name>` points at it, and Super+Space lists the desktop entry. `appimage update` swaps in a newer file you already downloaded and keeps that command name. Quit the app first. Hyprluggage does not download the new version. A successful install, update, or remove prints an `[OK]` line. AppImages need FUSE2. If it is missing, the helper warns and still installs the link:

```bash
sudo pacman -S --needed fuse2
```

[OmaCal](https://github.com/x3me/omacal)'s own installer is also fine. It already drops `~/.local/bin/omacal`:

```bash
curl -fsSL https://omacal.app/install.sh | sh
```

Start on login may still run an old `~/Downloads` path. Open OmaCal from the new command and toggle Start on login, or edit `Exec=` in `~/.config/autostart/omacal.desktop`. Hyprluggage leaves that file to OmaCal.

### OmaCal theme (optional)

Hyprluggage gives [OmaCal](https://github.com/x3me/omacal) the active theme's colors (static and dynamic) and updates them on every switch and every new wallpaper. The theme path is armed even when OmaCal is not detected. OmaCal has no theme setting, so Hyprluggage writes the Omarchy-style file OmaCal reads, at `~/.local/state/omarchy/current/theme`, before OmaCal starts. It never creates `~/.config/omarchy`.

In OmaCal, Settings > Appearance must be **Follow the desktop**; a pinned theme wins over the file.

Turn it off: `touch ~/.config/hyprluggage/omacal.off`. `hyprluggage doctor` shows the state. If you ever install Omarchy itself, Hyprluggage leaves its theme path alone.

### Making a theme with Aether

Aether is installed with Hyprluggage. Open it, build a palette from a wallpaper, and press **Apply**. Hyprluggage saves that as a theme named `<name> (aether)` and switches to it. Applying the same theme again replaces it, so later tweaks show up.

Leave **App templates** and **Desktop icons** alone. Apply only needs the palette and wallpaper. Hyprluggage themes the desktop from those.

Remove an Aether theme like any other: open the TUI with `Super + I` and choose **Delete Themes**, or run `hyprluggage remove`.

<a id="keybindings"></a>

### Keybindings

<details>
<summary><b>Applications</b></summary>

| Key | Action |
|-----|--------|
| `Super + Return` | Working terminal (Kitty default; change in Hyprluggage TUI) |
| `Super + B` | Browser |
| `Super + E` | File Manager (Thunar) |
| `Super + M` | Spotify |
| `Super + D` | Discord |
| `Super + O` | Obsidian |
| `Super + C` | Cursor |
| `Alt + C` | Calendar (OmaCal) |
| `Super + Alt + C` | Calculator (hyprmath) |
| `Super + /` | Bitwarden |
| `Super + Shift + C` | Cava |
| `Alt + M` | RMPC |
| `Alt + N` | Neovim |
| `Alt + Q` | Yazi |
| `Alt + /` | Btop |

</details>

<details>
<summary><b>Rofi Menus</b></summary>

| Key | Action |
|-----|--------|
| `Super + Space` | App launcher (fuzzy search, web search, calculator) |
| `Alt + ,` | Clipboard history (Enter copies, Ctrl+Delete removes one, Alt+Delete wipes) |
| `Alt + .` | Emoji Picker |
| `Super + Ctrl + B` | Power Profiles |
| `Super + Ctrl + Space` | Toggle Waybar |
| `Super + Alt + Space` | Wallpaper Picker |
| `Super + Shift + Space` | Theme Switcher |
| `Super + I` | Hyprluggage TUI |
| `Super + Alt + I` | Browse Themes |

</details>

<details>
<summary><b>Window Management</b></summary>

| Key | Action |
|-----|--------|
| `Super + Q` | Close Window |
| `Super + K` | Show All Keybindings |
| `Super + Shift + K` | Kill Application |
| `Super + Arrow` | Move Focus |
| `Super + Shift + Arrow` | Move Window |
| `Super + Ctrl + Left/Right` | Previous/Next Workspace |
| `Super + Page Up/Down` | Previous/Next occupied workspace (skips empty ones, new one up to 10, no wrap) |
| `Super + Shift + Page Up/Down` | Move window to previous/next occupied workspace and follow it |
| `Super + -` / `Super + =` | Resize Window |
| `Super + 1-9, 0` | Switch Workspace (1–10) |
| `Super + Shift + 1-9, 0` | Move to Workspace (1–10) |
| `Super + F` | Fullscreen |
| `Super + Alt + F` | Full width (fills the workspace, bar stays) |
| `Super + S` | Toggle scratchpad (full-size overlay; desktop behind it dims) |
| `Super + Alt + S` | Move window to scratchpad (stay on the current workspace) |
| `Super + grave` | Toggle Quake console (half-height; one tiled window is a centered 2:1 panel, a second spans the width) |
| `Super + Shift + grave` | Move window to Quake console (stay put) |
| `Super + Shift + V` | Toggle Floating |
| `Super + Shift + O` | Pop Window (Float & Pin) |

</details>

<details>
<summary><b>System</b></summary>

| Key | Action |
|-----|--------|
| `Super + L` | Screensaver |
| `Super + Shift + L` | Lock Screen |
| `Super + Escape` | Power Menu |
| `Super + N` | Dismiss Notifications |
| `Super + Ctrl + M` | Wiremix |
| `Super + Alt + U` | Share file |
| `Super + Ctrl + S` | Share folder |
| `Super + Shift + U` | Share clipboard |
| `Super + Backspace` | Toggle Transparency |
| `Super + Ctrl + Backspace` | Toggle Focus/Vibe Mode |

</details>

<details>
<summary><b>Screenshots & Recording</b></summary>

| Key | Action |
|-----|--------|
| `Super + P` | Screenshot |
| `Super + R` | Screen Record |
| `Super + Shift + R` | Record with Mic |
| `Super + Shift + P` | Color Picker |

</details>

<details>
<summary><b>Wallpapers</b></summary>

| Key | Action |
|-----|--------|
| `Super + Ctrl + Alt + Space` | Random Wallpaper |
| `Super + Alt + Left/Right` | Cycle Wallpapers |

</details>

<details>
<summary><b>Remote (VNC)</b></summary>

| Key | Action |
|-----|--------|
| `Ctrl + Alt` + same key | Twin of most Super binds |
| `Ctrl + Alt + K` | Show remote keybinds (twins, plus binds that do not use Super, such as `Alt + ,`) |
| `Ctrl + Alt + Space` | App launcher (VNC twin of Super+Space) |
| `Ctrl + Alt + S` | Scratchpad (twin of Super+S; Shift moves the window). Since v3.4.6 these chords are the scratchpad; they used to be Wiremix and Share clipboard |
| `Ctrl + Alt + Shift + F4` | Wiremix (Super+Ctrl+M). Before v3.4.6 this was Ctrl+Alt+S |
| `Ctrl + Alt + Shift + F` | Full width (Super+Alt+F). Plain Ctrl+Alt+F is fullscreen |
| `Ctrl + Alt + U` | Share file (Super+Alt+U) |
| `Ctrl + Alt + Shift + P` | Share clipboard (Super+Shift+U). Before v3.4.6 this was Ctrl+Alt+Shift+S; plain Ctrl+Alt+P is the screenshot |
| `Ctrl + Alt + Page Up/Down` | Previous/Next occupied workspace (twin; add Shift to move the window) |
| `Ctrl + Alt + [` | Quake console (twin of Super+grave; Shift moves the window). Gatwy keeps Ctrl+Alt+grave for its side panel |

Some Space-family theme chords are remapped under Ctrl+Alt — see [`.config/hypr/VNC.md`](.config/hypr/VNC.md).

</details>

See [.config/hypr/bindings.lua](.config/hypr/bindings.lua), [tiling.lua](.config/hypr/tiling.lua), and [media.lua](.config/hypr/media.lua) for the full list.

---

## Components

| Component | Tool | Description |
|-----------|------|-------------|
| Compositor | [Hyprland](https://hyprland.org/) | Wayland compositor with smooth animations and window management |
| Bar | [Waybar](https://github.com/Alexays/Waybar) | Highly customizable status bar with modules for system info, workspaces, and more |
| Launcher | [Rofi](https://github.com/lbonn/rofi) | Application launcher and menu system with multiple modes |
| Wallpaper | [awww](https://codeberg.org/LGFae/awww) | Wayland wallpaper daemon (theme wallpapers + Matugen) |
| OSD | [SwayOSD](https://github.com/ErikReider/SwayOSD) | On-screen display for volume, brightness, and caps lock |
| Terminal | [Kitty](https://sw.kovidgoyal.net/kitty/) / [Ghostty](https://ghostty.org/) / [Alacritty](https://alacritty.org/) | All three installed; Kitty is the default Super+Return terminal and system TUI host. Pick Ghostty or Alacritty as the working terminal from the Hyprluggage TUI. Alacritty also runs the screensaver. |
| File Manager | [Thunar](https://docs.xfce.org/xfce/thunar/start) (GUI) / [Yazi](https://github.com/sxyazi/yazi) (CLI) | Dual file managers for GUI and terminal workflows |
| Calculator | [hyprmath](https://github.com/Jmartgraphix/hyprmath) | Terminal calculator tape (Standard + Scientific); launcher still does one-shot math. `HYPRMATH_REF=v0.1.0 hyprluggage update` pins a release; otherwise the newest `vX.Y.Z` is installed. |
| Notifications | [Mako](https://github.com/emersion/mako) | Lightweight notification daemon with theme support |
| Lock screen | [Hyprlock](https://github.com/hyprwm/hyprlock) | Secure lock screen integrated with Hyprland |
| Theme engine | [Matugen](https://github.com/InioX/matugen) | Material You color palette generator from wallpapers |
| Music | [MPD](https://musicpd.org/) + [RMPC](https://github.com/mierak/rmpc) | Music Player Daemon with terminal client for music playback |
| Visualizer | [Cava](https://github.com/karlstav/cava) | Audio spectrum visualizer for terminal |
| Editor | [Neovim](https://neovim.io/) | Modern Vim fork with LSP support and theme integration |
| Shell | [Fish](https://fishshell.com/) + [Starship](https://starship.rs/) | User-friendly shell with fast, customizable prompt |
| Remote desktop | [wayvnc](https://github.com/any1/wayvnc) / [Sunshine](https://github.com/LizardByte/Sunshine) | VNC and Moonlight for the Hyprland session (Ctrl+Alt Super twins) |

---

## Customization

All configuration files are located in `~/.config/`. You can edit them directly—they won't be overwritten by theme switches.

**Key customization locations:**
- **Keybindings:** `~/.config/hypr/bindings.lua` - Modify or add shortcuts
- **Hyprland settings:** `~/.config/hypr/` - Window rules, animations, monitors (Lua; `hyprland.lua` is the entry)
- **Waybar:** `~/.config/waybar/` - Status bar modules and styling
- **Rofi:** `~/.config/rofi/` - Launcher appearance and scripts. Favorites, aliases (`ff firefox.desktop`), and hidden apps are one per line in `~/.config/rofi/launcher/`.
- **Terminal:** `~/.config/kitty/`, `~/.config/ghostty/`, or `~/.config/alacritty/` - Terminal settings
- **Shell:** `~/.config/fish/` - Fish shell configuration

**Theme customization:**
- Each theme's configs are in `~/hyprluggage/themes/<theme-name>/.config/`
- Copy a theme to create your own: `cp -r themes/monochrome themes/my-theme`
- Edit colors, wallpapers, and configs in your custom theme

**Note:** Theme switches only update colors and wallpapers. Your custom config edits are preserved.

---

## Structure

```
~/hyprluggage/
├── .config/
│   ├── hypr/           # Hyprland (compositor, bindings, VNC mods)
│   ├── waybar/         # Status bar
│   ├── rofi/           # Launcher & menus
│   ├── mako/           # Notifications
│   ├── swayosd/        # OSD (volume/brightness)
│   ├── wayvnc/         # Remote desktop server
│   ├── kitty/          # Terminal (system TUIs + default Super+Return)
│   ├── ghostty/        # Terminal (optional working terminal)
│   ├── alacritty/      # Terminal (screensaver + optional working terminal)
│   ├── nvim/           # Neovim
│   ├── fish/           # Shell
│   ├── tmux/           # Terminal multiplexer
│   ├── yazi/           # File manager (CLI)
│   ├── mpd/            # Music daemon
│   ├── rmpc/           # Music player
│   ├── matugen/        # Theme generator templates
│   └── lazygit/        # Git UI
├── .local/bin/         # Helper scripts (VNC, clipboard bridge, etc.)
├── themes/             # Theme configs (colors, wallpapers)
├── .config/hypr/
│   ├── profiles/       # desktop.lua, laptop.lua, nvidia.lua
│   └── ...
├── .local/bin/         # hyprluggage-hw-ensure, hypr-vnc-mod, sunshine-mod-bridge, ...
├── scripts/            # Utility scripts
└── install/            # Installer
    ├── packages.sh     # Package lists
    ├── stow.sh         # Dotfile deployment
    ├── services.sh     # Systemd services (profile-aware)
    ├── logind-laptop.conf  # Lid ignore drop-in (laptop)
    └── themes/         # Hyprluggage theme system
```

Runtime stubs (outside the git tree): `~/.local/state/hyprluggage/profile.lua`, `gpu.lua`, and optional `monitors-local.lua` / `envs-local.lua` / `weather-location`.

### Host overlays

A fresh install is usable with **no** host files. Overlays are opt-in when something looks wrong (layout, HiDPI Qt, audio priority, weather). Discover them with:

```bash
hyprluggage host            # paths + recipes
hyprluggage host envs       # QT / HiDPI snippet
hyprluggage monitors save   # write monitors-local.lua from hyprctl
```

| Overlay | Path | When |
|---|---|---|
| Monitors | `~/.local/state/hyprluggage/monitors-local.lua` | Custom scale/position/mirror |
| Env / HiDPI | `~/.local/state/hyprluggage/envs-local.lua` | Qt apps look wrong (needs logout/login) |
| Weather | `~/.local/state/hyprluggage/weather-location` | Waybar weather city (picker or edit) |
| Audio priority | `~/.config/wireplumber/...` (not stowed) | Prefer a USB DAC — copy from [`examples/wireplumber/`](examples/wireplumber/) |

Shared [`.config/hypr/monitors.lua`](.config/hypr/monitors.lua) only ships a catch-all `preferred`/`auto` rule plus laptop eDP binds. `hyprluggage update` / stow never overwrite state overlays.

---

## Remote desktop (VNC)

Hyprluggage includes **wayvnc**, **Sunshine**, and **Ctrl+Alt** Super-key twins for remote access (Gatwy/noVNC and Moonlight), because Super often does not reach the remote session.

- At the desk: Super works as usual.
- Over VNC or Sunshine: use **Ctrl+Alt** instead of Super; **Ctrl+Alt+K** shows remote keybinds, including binds that do not use Super (`Alt + ,` clipboard history). Scratchpad is **Ctrl+Alt+S** (Shift moves the window). The Quake console is **Ctrl+Alt+[** because Gatwy keeps Ctrl+Alt+grave.
- Some Space-family theme chords are remapped under Ctrl+Alt (documented in VNC.md).
- Fresh install enables `wayvnc` and `wayvnc-clipboard-bridge` user units via `install/services.sh`.
- If Sunshine is installed, a fresh install enables `sunshine-mod-bridge` so Moonlight streams get the same twins. Existing installs: `systemctl --user enable --now sunshine-mod-bridge`.
- Fresh install asks before enabling `sshd`. Saying yes installs `sshd_config.d/hyprluggage.conf` so password login is off. The firewall still allows SSH (`22/tcp`). LocalSend (`53317` TCP/UDP), KDE Connect (TCP/UDP `1714–1764`), and Steam Remote Play (TCP `27036–27037`, UDP `27031–27036`) are allowed from the connected IPv4 LAN only. The installer does not open VNC (`5900`); keep that as a source-limited rule for Gatwy. On **laptop** profile, UFW is enabled; on **desktop**, UFW stays inactive unless it was already active.

See [`.config/hypr/VNC.md`](.config/hypr/VNC.md) for setup, remaps, and files.

---

## Troubleshooting

**Colors not updating?**
```bash
hyprluggage reload
```

**Symlinks broken?**
```bash
hyprluggage fix
```

**Theme not applying?**
- Check that `~/.config/hyprluggage/current` exists and is a symlink
- Verify the theme exists: `hyprluggage list`
- Try reloading: `hyprluggage reload`

**Installation issues?**
- Ensure you have internet connection
- Check you have sudo/root access
- Verify you're on Arch Linux or CachyOS
- See [install/themes/README.md](install/themes/README.md) for theme-specific issues

**Migrating an old greetd config**

Do this only while sitting at the machine, then reboot. Do not restart greetd over VNC or SSH. `~/.config/uwsm/env` already puts `~/.local/bin` on PATH, so Waybar can find nmwire and hyprmath without this. Keep `[initial_session]` if it is already there, and do not add it if it is absent.

```bash
sudo cp /etc/greetd/config.toml /etc/greetd/config.toml.bak
sudo install -Dm755 ~/hyprluggage/.local/bin/hyprluggage-session /etc/greetd/hyprluggage-session
sudo install -Dm755 ~/hyprluggage/.local/bin/hyprluggage-session /usr/local/bin/hyprluggage-session
```

Point `[default_session]` at `tuigreet --asterisks --cmd /etc/greetd/hyprluggage-session`. If `[initial_session]` exists, set its command to `/etc/greetd/hyprluggage-session` and leave its user line alone. Install `install/tuigreet-config.toml` to `/etc/tuigreet/config.toml` when that file is missing. Reboot, then run `hyprluggage doctor`.

**Hyprland not starting / greetd login loops back to tuigreet?**
- Check: `journalctl -u greetd -b` and `~/.local/state/hyprluggage/session.log`
- If you see `greeter exited without creating a session` / `start-limit-hit`, tuigreet's session command is wrong — it must use `--cmd`.
- After pulling a greetd fix, re-apply as the install user. **Do this at the machine, not over VNC or SSH:** restarting greetd ends the Hyprland session and wayvnc, so you lose a remote connection. Rebooting instead of the last line also works.

```bash
cd ~/hyprluggage && git pull
sudo install -Dm755 ~/hyprluggage/.local/bin/hyprluggage-session /etc/greetd/hyprluggage-session
sudo mkdir -p /etc/tuigreet
sudo install -Dm644 ~/hyprluggage/install/tuigreet-config.toml /etc/tuigreet/config.toml
sed "s/{{USER}}/$USER/g" ~/hyprluggage/install/greetd-config.toml | sudo tee /etc/greetd/config.toml
sudo systemctl reset-failed greetd
sudo systemctl restart greetd
```

If it still loops, check:
- `/tmp/hyprluggage-session-$(id -u).log`
- `~/.local/state/hyprluggage/session.log`
- `journalctl -u greetd -b --no-pager | tail -50`

**Keybindings not working?**
- Check `~/.config/hypr/bindings.lua` (and `tiling.lua` / `media.lua`) for conflicts
- Reload Hyprland config: `hyprctl reload`
- Verify the keybinding syntax is correct
- Over VNC or Sunshine, use Ctrl+Alt instead of Super — see [VNC.md](.config/hypr/VNC.md)

**Need more help?**
- Check the [full keybindings list](.config/hypr/bindings.lua)
- Run `hyprluggage help` for command reference
- [Report a bug](https://github.com/Jmartgraphix/hyprluggage/issues/new?template=bug_report.yml)

---

## Uninstallation

To remove the whole install (symlinks, restored backups, shell PATH, desktop entries, and optionally packages):

```bash
cd ~/hyprluggage && ./uninstall.sh
```

The uninstaller will:
- Remove all symlinks from your home directory
- Restore any backed-up configs (from `~/dotfiles-backup*`)
- Optionally remove installed packages (you choose which ones)
- Clean up shell configuration
- Remove desktop entries

**Note:** Your custom edits in `~/.config/` will be preserved if they weren't symlinks. Backups are created during installation in `~/dotfiles-backup*`.

To delete themes, or remove only the theme config in `~/.config/hyprluggage`:

```bash
hyprluggage uninstall
```

---

## Credits

**Inspiration:** HyprLuggage is inspired by Terry Pratchett's Discworld series, specifically The Luggage—a magical, multi-legged chest made of Sapient Pearwood that is fiercely loyal to its owner.

Learned a lot from these projects:
- [vyrx-dev/dotfiles](https://github.com/vyrx-dev/dotfiles)
- [basecamp/omarchy](https://github.com/basecamp/omarchy)

Wallpapers: [Jmartgraphix/Wallpapers](https://github.com/Jmartgraphix/Wallpapers)

---

<div align="center">

**[Report Bug](https://github.com/Jmartgraphix/hyprluggage/issues/new?template=bug_report.yml)** · **[Request Feature](https://github.com/Jmartgraphix/hyprluggage/issues/new?template=feature_request.yml)** ·

</div>
