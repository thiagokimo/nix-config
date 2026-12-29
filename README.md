# ❄️ thiagokimo's NixOS & Home Manager Configuration

<div align="center">

[![NixOS](https://img.shields.io/badge/NixOS-Determinate_Weekly-blue.svg?logo=nixos&logoColor=white&style=for-the-badge)](https://nixos.org)
[![Hyprland](https://img.shields.io/badge/WM-Hyprland_(Lua)-4bbaea.svg?logo=hyprland&logoColor=white&style=for-the-badge)](https://hyprland.org)
[![Noctalia Shell](https://img.shields.io/badge/Shell-Noctalia-7daea3.svg?style=for-the-badge)](https://github.com/noctalia-dev/noctalia-shell)
[![Nixvim](https://img.shields.io/badge/Editor-Nixvim-339933.svg?logo=neovim&logoColor=white&style=for-the-badge)](https://github.com/nix-community/nixvim)
[![Stylix](https://img.shields.io/badge/Theming-Stylix_(Gruvbox)-ff69b4.svg?style=for-the-badge)](https://github.com/nix-community/stylix)
[![Helper](https://img.shields.io/badge/CLI-nh_(nix--helper)-d3869b.svg?style=for-the-badge)](https://github.com/viperML/nh)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](LICENSE)

*A modular multi-host setup managed through **Nix Flakes** and **flake-parts**, featuring **Determinate Systems cooled channels**, a unified **Gruvbox Dark Hard** palette, a Lua-compiled **Hyprland** desktop powered by **Noctalia Shell**, declarative **Nixvim**, a **Starship** prompt styled like the bar, low-latency **Kanata** dual-role keys, a self-hosted CI server, and **nh** workflow automation.*

---

[Key Features](#-key-features) • [Screenshots](#-screenshots) • [Architecture & Flake Design](#%EF%B8%8F-architecture--flake-design) • [Hardware & Hosts](#%EF%B8%8F-hardware--hosts) • [Desktop & Noctalia Shell](#-desktop--noctalia-shell) • [System Services & Base](#%EF%B8%8F-system-services--base) • [CLI, Nixvim & User Space](#-cli-nixvim--user-space) • [Directory Layout](#-directory-layout)

</div>

---

## ✨ Key Features

- **❄️ Determinate Systems Cooldown Channels**: Tracks Determinate Systems weekly cooled unstable (`nixpkgs-weekly`) for stability, with the chilled stable channel (`nixpkgs-26.05-chilled`) available as `pkgs.stable`.
- **🌳 Dendritic Flake Layout**: Every file under `features/` and `hosts/` is a flake-parts module loaded by `import-tree`. A host picks its features from named feature sets, and one NixOS and one Home Manager configuration are built per host.
- **🎛️ Multi-Host Hardware Profiles**:
  - **Framework 13 (AMD)**: LUKS disk encryption, AMD microcode and KVM, 2256×1504 display.
  - **ThinkPad T14 Gen 2 (Intel)**: Curated `nixos-hardware` profile, LUKS disk encryption, 8GB swapfile, an ACPI table fix for a thermal sensor firmware bug, and standby CI runners.
  - **ThinkPad T14s (Intel)**: Headless home server and self-hosted CI runner. Curated `nixos-hardware` profile, LUKS disk encryption unlocked by the TPM at boot, 8GB swapfile, battery charge capped at 80%, and never sleeps with the lid closed.
  - **Raspberry Pi 4 (Argon ONE M.2)**: Small always-on server on `aarch64-linux`, booting from the case’s M.2 SATA SSD. `nixos-hardware` profile with the mainline kernel, the Argon ONE fan and power button daemon, and zram swap.
- **🎨 System-Wide Gruvbox Aesthetics (Stylix)**: System and user space share the **Gruvbox Dark Hard** base16 palette, **Bibata-Modern-Ice** cursors and **JetBrainsMono Nerd Font**. Wallpapers come from [`thiagokimo/nix-wallpapers`](https://github.com/thiagokimo/nix-wallpapers).
- **🏷️ Per-Host Identity**: Each host has an accent color and a glyph. They mark the launcher, focused workspace and prompt, and over SSH they tint the kitty window, title it with the host and color its Hyprland border, so a remote shell can't pass for a local one.
- **🌀 Lua-Compiled Hyprland Desktop**: Hyprland configured through a generated `hyprland.lua`, with spring animations, a rotating gradient border, smart gaps, blur and dwindle layout.
- **🌖 Noctalia Shell**: A single floating top bar made of blurred "islands", glass panels, rotating wallpapers, Belo Horizonte live weather, media controls and an audio visualizer, plus a **display-resolution-aware lock screen** whose widget positions are computed per host.
- **⚡ Fully Declarative Nixvim**: Complete Neovim environment maintained in Nix with `neo-tree`, `lualine`, `bufferline`, `vim-nix` and `dart-vim-plugin`.
- **⌨️ Low-Latency Dual-Role Keys (Kanata)**: Hardware-level keyboard remap daemon intercepting `uinput` to provide tap-for-Escape and hold-for-Ctrl on both Caps Lock and Left Control (`(tap-hold 100 200 esc lctrl)`).
- **🤖 Self-Hosted CI**: The T14s runs GitHub Actions runners for this repository and others. The T14 keeps standby runners that start only when the T14s has been unreachable over Tailscale for 10 minutes.
- **📟 Uptime Monitoring**: The Pi runs Gatus, which checks every host over Tailscale (ping and SSH) and pushes alerts through a self-hosted ntfy to the phone when a server goes down and when it comes back. Laptops only show on the dashboard. Any system service that fails on the Pi or the T14s is pushed too, with its last log lines.
- **🚀 nh (Nix CLI Helper) & Automated GC**: Integrated `nh` for switching (`nrs` and `hms` aliases, and `sysup` to update a host in one go) alongside weekly Nix store optimization and garbage collection (`--delete-older-than 7d`).
- **🌐 Secure Mesh Networking (Tailscale)**: Tailscale service with trusted interface routing (`tailscale0`) and loose reverse-path filtering.

---

## 📸 Screenshots

<div align="center">

### 🌌 Desktop Workspace
![Desktop Setup](https://i.imgur.com/KKgvtM6.png)
*An empty workspace under the Noctalia top bar: workspaces on the left, weather and clock in the center, system status on the right, over a wallpaper rotated from nix-wallpapers.*

---

### 💻 Developer Environment
![Nixvim and Yazi](https://i.imgur.com/lp0aGkq.png)
*Nixvim editing `flake.nix` next to the Yazi file manager, both in translucent kitty windows.*

---

### 📊 Fastfetch
![Fastfetch](https://i.imgur.com/dkp7zZ0.png)
*Fastfetch with its System, Hardware, Desktop & Network and Development cards colored from the Stylix palette, under the Starship prompt and its host island.*

---

### 🔍 App Launcher
![Noctalia Launcher](https://i.imgur.com/voVrPkm.png)
*The Noctalia launcher browsing app categories, floating over Chrome.*

</div>

> All screenshots were taken on the `t14` (1920×1080) with `SUPER + PRINT`. They show the desktop, a workspace with `nvim` and `yazi` side by side, `fastfetch` in a single kitty window, and the launcher (`SUPER + SPACE`) over Chrome.

---

## 🏗️ Architecture & Flake Design

The flake follows the dendritic pattern on top of [flake-parts](https://flake.parts): every `.nix` file is a flake-parts module, except the generated hardware configurations and the color helpers in `lib/`. `flake.nix` imports the typed `vars` option and its values in `vars.nix`, and `import-tree` loads every file in `features/` and `hosts/`. Each feature adds a NixOS module, a Home Manager module or both to `flake.modules`, and several files can add to the same feature. Each host file sets everything about one machine in `vars.hosts`: its system, display, accent, features and own NixOS module. `modules/flake/hosts.nix` then builds one NixOS and one Home Manager configuration per host, from its own module and the features it lists. No module receives `specialArgs`: values come from the flake scope.

### System Architecture Diagram

```mermaid
graph TD
    Inputs["Inputs<br/>Determinate Systems nixpkgs (weekly and stable),<br/>flake-parts, import-tree, home-manager, nixvim,<br/>stylix, noctalia, painel, nixos-hardware,<br/>nix-flatpak, nix-wallpapers"] --> Flake
    Flake["flake.nix<br/>flake-parts mkFlake"]

    subgraph FlakeLevel ["Flake-level modules"]
        VarsOpt["modules/flake/vars.nix<br/>declares the typed vars option"]
        Vars["vars.nix<br/>user, app defaults, feature sets"]
        subgraph Features ["features/ (loaded by import-tree)"]
            BaseF["base, on every host:<br/>cli, core, firmware, nvim, ssh,<br/>stylix, tailscale, zsh"]
            LaptopF["laptop, on framework and t14:<br/>ai, audio, bluetooth, desktop, docker, gaming,<br/>hyprland, kanata, painel, ssh-agent"]
            ServerF["per host:<br/>t14s: ai, docker, failure-alerts, github-runners,<br/>jellyfin, ssh-agent, vaultwarden, watchdog<br/>t14: github-runners (standby)<br/>pi: failure-alerts, monitoring,<br/>vaultwarden-backup, watchdog"]
            PausedF["paused, on no host:<br/>adguard, proxy"]
        end
        subgraph Hosts ["hosts/ (loaded by import-tree)"]
            HostFiles["hosts/framework, t14, t14s, pi<br/>each machine: system, display, accent,<br/>features from the feature sets,<br/>and its own NixOS module"]
        end
        HostsMod["modules/flake/hosts.nix<br/>builds every host"]
    end

    Flake -->|imports| FlakeLevel
    Vars -->|sets| VarsOpt
    HostFiles -->|sets vars.hosts.NAME| VarsOpt
    BaseF -->|define| FlakeModules
    LaptopF -->|define| FlakeModules
    ServerF -->|define| FlakeModules
    PausedF -.->|define| FlakeModules
    FlakeModules["flake.modules<br/>nixos.* and homeManager.*"]

    VarsOpt -->|config.vars| HostsMod
    FlakeModules -->|features each host lists| HostsMod

    subgraph Outputs ["Flake Outputs"]
        NixOS["nixosConfigurations<br/>framework, t14, t14s, pi"]
        HomeM["homeConfigurations<br/>thiago@host"]
        Checks["checks<br/>Alejandra and builds"]
        PerSystem["packages, overlays,<br/>formatter, devShell"]
    end

    HostsMod --> NixOS
    HostsMod --> HomeM
    HostsMod --> Checks
    Flake -->|pkgs/, overlays/| PerSystem

    Colors["lib/colors.nix<br/>hex to RGB, color mixing"]
    Monitoring["lib/monitoring.nix<br/>Gatus check helpers"]
    BaseF -.->|fastfetch colors| Colors
    LaptopF -.->|kitty SSH and painel colors| Colors
    ServerF -.->|jellyfin, monitoring| Monitoring
    PausedF -.->|adguard| Monitoring

    style Flake fill:#7daea3,stroke:#3c3836,stroke-width:2px,color:#282828
    style VarsOpt fill:#7daea3,stroke:#3c3836,stroke-width:1px,color:#282828
    style Vars fill:#7daea3,stroke:#3c3836,stroke-width:1px,color:#282828
    style HostFiles fill:#7daea3,stroke:#3c3836,stroke-width:1px,color:#282828
    style BaseF fill:#89b482,stroke:#3c3836,stroke-width:1px,color:#282828
    style LaptopF fill:#89b482,stroke:#3c3836,stroke-width:1px,color:#282828
    style ServerF fill:#89b482,stroke:#3c3836,stroke-width:1px,color:#282828
    style PausedF fill:#a89984,stroke:#3c3836,stroke-width:1px,color:#282828,stroke-dasharray:4
    style FlakeModules fill:#89b482,stroke:#3c3836,stroke-width:2px,color:#282828
    style HostsMod fill:#a9b665,stroke:#3c3836,stroke-width:2px,color:#282828
    style Colors fill:#d8a657,stroke:#3c3836,stroke-width:1px,color:#282828
    style Monitoring fill:#d8a657,stroke:#3c3836,stroke-width:1px,color:#282828
    style NixOS fill:#d3869b,stroke:#3c3836,stroke-width:2px,color:#282828
    style HomeM fill:#e78a4e,stroke:#3c3836,stroke-width:2px,color:#282828
    style Checks fill:#d8a657,stroke:#3c3836,stroke-width:2px,color:#282828
    style PerSystem fill:#d8a657,stroke:#3c3836,stroke-width:2px,color:#282828
```

### Building the Hosts (`modules/flake/hosts.nix`)

For each host in `vars.hosts`, it builds:

- **`nixosConfigurations.<host>`**: a `nixosSystem` from the host's own module (`vars.hosts.<host>.nixos`, set in `hosts/<host>/default.nix`) and the NixOS modules of the features it lists. It also sets `networking.hostName`.
- **`homeConfigurations."thiago@<host>"`**: a standalone Home Manager configuration from the Home Manager modules of the host's features. It also sets the `host.name` option, which features use to read the host's display, accent and icon.
- **`checks`**, for the hosts of each system:
  - **Formatting**: Validates repository Nix formatting against `alejandra`.
  - **NixOS Toplevel Builds**: Builds the system toplevel of each host.
  - **Home Manager Activations**: Builds the activation package of each host.

A host that lists a feature no file defines fails evaluation with an error that names it.

`lib/colors.nix` works on bare hex colors: `hexToRgb` turns Stylix colors into RGB ANSI escape codes for `features/cli/fastfetch.nix`, and `mix` blends two colors for the per-host SSH schemes in `features/desktop/kitty.nix`.

### Continuous Integration (`.github/workflows/nix-ci.yml`)

Every push to `main` runs on the self-hosted runner on `t14s`: it checks formatting with `nix fmt` and evaluates every flake check with `nix flake check --no-build`. The workflow has no `pull_request` trigger, so code from forks never runs on that machine.

### Package Channels & Overlays

1. **Determinate Systems Weekly (`nixpkgs`)**: Unstable channel curated and cooled weekly to keep broken upstream builds out.
2. **Determinate Systems Chilled (`nixpkgs-stable`)**: Pinned stable release channel exposed via the `pkgs.stable` overlay (`overlays/default.nix`).
3. **Local Packages Overlay**: Adds the packages defined in `pkgs/` to `pkgs`.
4. **Developer Shell (`devShells.default`)**: Environment with `alejandra` (formatter), `nixd` (Nix language server) and `antigravity-ide`.

---

## 🖥️ Hardware & Hosts

Each host is defined in `hosts/<host>/default.nix`: its system, display, accent, icon and features in `vars.hosts.<host>`, and its own NixOS module (hardware, `nixos-hardware` profile, swap and anything only that machine needs), next to its generated `_hardware-configuration.nix`. Hosts build their features from the sets in `vars.featureSets`. Every host gets the `base` features: cli, core, firmware, nvim, ssh, stylix, tailscale and zsh. The laptops (`framework`, `t14`) and `gaming-desktop` also get ai, audio, bluetooth, desktop, docker, gaming, hyprland, kanata, painel and ssh-agent, which forwards the agent into hosts with `forwardAgent`, the `pi` for now. `t14s` adds ai, docker, failure-alerts, github-runners, jellyfin, ssh-agent, vaultwarden and watchdog, and `t14` also lists github-runners as its standby. `pi` adds failure-alerts, monitoring, vaultwarden-backup and watchdog, on `aarch64-linux`.

| Hostname | Platform / CPU | Target Machine | Resolution | Storage / Swap | Special Hardware Configurations |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`framework`** | `x86_64-linux`<br>AMD Ryzen | Framework Laptop 13 | `2256×1504`<br>(eDP-1) | LUKS Encrypted<br>Swap Partition | AMD microcode, `kvm-amd`, yellow accent. |
| **`t14`** | `x86_64-linux`<br>Intel Gen 2 | Lenovo ThinkPad T14 | `1920×1080`<br>(eDP-1) | LUKS Encrypted<br>8GB `/swapfile` | `nixos-hardware` T14 module, ACPI SSDT override fixing a missing method that disabled a thermal zone, standby GitHub runners, aqua accent. |
| **`gaming-desktop`** | `x86_64-linux`<br>AMD Ryzen 9 5900X | Gaming desktop, RTX 3080 | `3840×2160` at 1.5<br>(HDMI-A-1) | LUKS Encrypted, TPM unlock<br>8GB `/swapfile`<br>Steam library on its own SSD | NVIDIA driver with the open kernel modules, VA-API on NVDEC, AMD microcode and `amd_pstate`, disks found by label, boot menu editor off, red accent with a gamepad glyph. |
| **`t14s`** | `x86_64-linux`<br>Intel | Lenovo ThinkPad T14s (home server) | Headless | LUKS Encrypted<br>8GB `/swapfile` | `nixos-hardware` T14s module, TPM disk unlock with the boot menu editor off, battery charge capped at 80%, GitHub Actions runners, never sleeps with the lid closed, TLP off, user services kept running without a login, purple accent with a server glyph. |
| **`pi`** | `aarch64-linux`<br>Broadcom BCM2711 | Raspberry Pi 4 in an Argon ONE M.2 case | Headless | M.2 SATA SSD over USB 3<br>zram swap | `nixos-hardware` Raspberry Pi 4 module with the cached mainline kernel, extlinux instead of systemd-boot, Argon ONE fan curve and power button, Gatus and ntfy uptime monitoring, failed-service alerts, Wi-Fi country set to Brazil, red accent with a Raspberry Pi glyph. |

### Updating a Host

`sysup` brings a host up to date with `main` in one command. It refuses to start with uncommitted changes in `~/.config/nix-config`, and stops at the first step that fails:

1. `git pull --ff-only` in `~/.config/nix-config`, over HTTPS: the repository is public, so the pull needs no SSH key and never stops for a passphrase (the remote keeps its SSH address for pushing)
2. `nh os switch` (asks for the sudo password)
3. `nh home switch`
4. `firmware-update -y --no-reboot-check`: installs firmware updates but never reboots, so a session or a CI job isn't cut off; they install at the next reboot

```sh
sysup                  # on the host itself
ssh -t t14s sysup      # on another host, over Tailscale
```

It's a script rather than a zsh alias, so it also runs in a non-interactive SSH command. `-t` gives `nh` a terminal for the sudo prompt. A host that doesn't have `sysup` yet gets it from its first update by hand: `git pull --ff-only && nrs && hms`.

Each step prints a `==> ` line (`==> pull`, `==> nixos`, `==> home`, `==> firmware`). On a host with painel, `sysup` runs as a [painel job](https://github.com/thiagokimo/nix-painel#jobs), so painel's jobs panel and HUD show which step it's on and how it ended.

To update every host at once, from a laptop or the desktop:

```sh
sysup all              # this host and every other one that's online and lets it log in
sysup t14s pi          # only those
```

It starts one painel job per host (`sysup-t14s`, `sysup-pi`…), each in the background in its own tmux session: `sysup` here, `ssh -t <host> sysup` for the others. painel follows them all, and shows `⌨ password?` on a job waiting for its sudo password. Enter on a job watches it live and takes the password, `ctrl+b d` goes back to painel; `o` shows a finished job's output, `x` dismisses it. It's also in painel's scripts as `sysup-all` (`sua`). From a terminal, `painel job list` and `painel job attach <name>` do the same.

### Updating the Flake Inputs

`flake.lock` is shared by every host, so it changes in one place, by hand, through a PR, and reaches the other hosts with `sysup`. On a laptop with `main` checked out:

```sh
git switch -c flake-update-$(date +%F)
nix flake update                     # run it again if a download times out
nix flake check --no-build && nh os build .
git commit -m "Updates flake" flake.lock
sysup                                # try it on this host before the PR
```

Then push the branch and open the PR. Once it's merged, `git switch main` there, and `sysup` on every host.

---

## 🌖 Desktop & Noctalia Shell

### Lua-Powered Hyprland (`features/hyprland`)

Rather than maintaining a flat configuration file, `features/hyprland/hyprland.nix` generates `~/.config/hypr/hyprland.lua`:
- **Look**: Dwindle layout, gaps of `6`/`14`, rounding `14`, inactive window opacity `0.92`, a rotating orange-yellow-aqua gradient border, a faint glow around the focused window, and blur on translucent windows and Noctalia's bars and panels.
- **Smart Gaps**: A lone tiled window fills the screen without gaps, border or rounding.
- **Animations**: Spring-based (`snappy`) window and workspace motion with eased fades and slide-in layers.
- **Window Rules**: Steam pinned to workspace 7, rmpc and Pavucontrol to workspace 9, utilities and file dialogs floating and centered, and SSH windows bordered in the remote host's accent.
- **Keybindings**: Noctalia actions go through `noctalia msg`:
  - `SUPER + RETURN` / `SUPER + B` / `SUPER + E`: kitty, Chrome, Yazi
  - `SUPER + SPACE`: Toggle application launcher
  - `SUPER + SHIFT + L`: Lock screen
  - `SUPER + PRINT`: Fullscreen screenshot to `~/Media/Pictures/Screenshots`
  - `SUPER + SHIFT + PRINT`: Interactive region screenshot
  - `SUPER + CTRL + 6/8/9`: Open Chrome; btop and Nixvim in this repository; or rmpc and Pavucontrol on their workspaces
  - `SUPER + N` / `SUPER + M`: Minimize a window to a special workspace and bring it back
  - Hardware keys: Audio mute, volume up/down, brightness up/down, and locking on lid close.

### Noctalia Shell (`features/hyprland/noctalia.nix`)

A unified desktop shell with the bar, launcher, notifications, wallpapers and lock screen:
- **Floating Top Bar**: The bar itself is transparent, and its widgets sit in blurred capsule "islands":
  - **Left**: NixOS launcher in the host's accent, workspaces, active window title, and media controls with an audio visualizer.
  - **Center**: Weather and clock.
  - **Right**: CPU usage that expands to RAM and temperature on hover; tray, network, Bluetooth, volume, brightness and battery; notifications, clipboard history and session menu.
- **Glass Panels**: Control center, wallpaper and session panels float with a glass effect.
- **Wallpaper Rotation**: Every 30 minutes, a random image from `nix-wallpapers`, linked to `~/Media/Pictures/Wallpapers`.
- **Dynamic Lock Screen Layout**:
  Lock screen widget coordinates are computed from the active host's screen size (`vars.hosts.<host>.display`):
  - Clock anchored at `cy = height * 0.25`, system monitor at `cx = width * 0.75`, weather at `cx = width * 0.25`, audio visualizer centered, and login box at `cy = height - 128`.
- **Live Weather**: Weather for Belo Horizonte, displayed in Celsius with graphical effects.

---

## ⚙️ System Services & Base

System capabilities provided by features:

- **Low-Latency Kanata Daemon (`features/kanata.nix`)**:
  Interception service running under dedicated `uinput` permissions that turns both **Caps Lock** and **Left Control** into dual-role keys: tapping outputs `Escape` and holding outputs `Left Control` (`tap-hold 100 200 esc lctrl`).
- **Tuigreet Login (`features/hyprland/login.nix`)**:
  greetd runs tuigreet, styled like painel: Gruvbox, the host's accent on the `user@host` title, the date and battery up top. The user is filled in, so it starts at the password and launches `start-hyprland`; F2 edits the command, F3 picks Hyprland or a plain shell (for when Hyprland is broken), F12 shuts down or reboots. The console gets the Gruvbox palette and Terminus at 16x32, since tuigreet runs on a TTY.
- **Tailscale Mesh VPN (`features/tailscale.nix`)**:
  Tailscale daemon with `tailscale0` set as a trusted firewall interface and `checkReversePath = "loose"` for exit-node and subnet compatibility.
- **PipeWire & WirePlumber (`features/audio.nix`)**:
  PipeWire with WirePlumber session management, 32-bit ALSA support, PulseAudio emulation (`pactl`) and JACK, plus `wiremix` and `pavucontrol` as mixers.
- **Bluetooth (`features/bluetooth.nix`)**: Powered on at boot, with `bluetui` in the terminal and the blueman applet on the desktop.
- **Firmware (`features/firmware`)**: `fwupd` with a `firmware-update` helper (`fwup` alias) that refreshes metadata, checks and installs updates, and `sysup`, which pulls this repository, rebuilds NixOS and Home Manager and then installs firmware updates without rebooting. It's a script, so it also runs over SSH: `ssh -t t14s sysup`.
- **painel (`features/painel`)**: My terminal home screen, from [nix-painel](https://github.com/thiagokimo/nix-painel): tools, scripts (`sysup`, firmware checks, `vwbackup`), projects and links in one place. Its config is generated here, in the Stylix colors with the host's accent, and it opens in kitty on the first workspace when Hyprland starts. Chrome's startup, home and new tab page is painel's start page, which nix-painel writes from the same settings: the same panels, prompt and keys, with tools, scripts and projects opening in kitty through `launch:` links that only run what painel lists. Only Chrome's policies live here.
- **GitHub Actions Runners (`features/github-runners.nix`)**:
  One runner service per repository. On `t14`, a timer checks every 2 minutes whether `t14s` is reachable over Tailscale, starts the ephemeral standby runners after 10 minutes of outage, and stops them once `t14s` returns, without interrupting a running job.
- **Watchdog (`features/watchdog.nix`)**:
  On the servers (`t14s`, `pi`), systemd pets the hardware watchdog every few seconds, so a frozen kernel or systemd gets the machine reset after 10 seconds, and a kernel panic reboots it after 10 seconds instead of leaving it hung. With the TPM unlock, the `t14s` comes back on its own. The `pi` also panics when a process waits on its USB SSD for 2 minutes.
- **Uptime Monitoring (`features/monitoring.nix`)**:
  Gatus checks each other host with a Tailscale address every minute (ICMP ping and a TCP check on SSH) and keeps its history in SQLite. Servers, the hosts without the desktop feature, alert after three failed checks and again when they recover, through ntfy on the same host. Both listen on the tailnet only: the dashboard on port 8080, ntfy on port 2586, topic `homelab`.
- **Failed Service Alerts (`failure-alerts` in `features/monitoring.nix`)**:
  A top-level systemd drop-in gives every system service `OnFailure=notify-failure@<name>`, which pushes “<service> failed on <host>” with the last 15 log lines to the same ntfy topic, straight to the monitoring host’s Tailscale address. The notifier resets the hook for itself, so it can’t trigger itself when ntfy is unreachable. Services that restart on failure only count once they give up. The other servers (`t14s`) watch the monitoring host in turn, since its own alerts can't report its outage: a second ntfy, tailnet only on port 2586, gets “pi is down” after three minutes without an answer from the pi's ntfy, and “pi is back” when it returns. Subscribe to `homelab` on `http://t14s:2586` in the ntfy app too.
- **Jellyfin (`features/jellyfin.nix`)**:
  Media server on the `t14s`, with Intel Quick Sync hardware transcoding (iHD driver, oneVPL, OpenCL tone mapping; set in Nix, so the dashboard can't change it); tailnet only on port 8096 (`media.lan` with the proxy). It reads the main user’s `~/Media` (`vars.user.mediaDir`, the same folder as the XDG Music, Pictures and Videos directories), bind-mounted read-only at `/media` inside the service, so the home folder stays closed and Jellyfin can’t change the files. Libraries are set up in the web wizard; media is copied in with `rsync`. Gatus, on the monitoring host, checks its health endpoint on every host that lists it and alerts when it fails.
- **Vaultwarden (`features/vaultwarden.nix`)**:
  Password manager server for the Bitwarden apps on the `t14s`, tailnet only: it listens on loopback, and `tailscale serve` answers at `https://t14s.<tailnet>` with a Let's Encrypt certificate, since the apps refuse plain HTTP. Sign-ups are off; accounts are invited from the admin page, which is only on while `/etc/vaultwarden.env` holds a token (the steps are in the file). The vault is copied every night to `/var/backup/vaultwarden`, and the `pi` (`vaultwarden-backup`) pulls that copy into a dated folder, keeping 30 nights, over SSH with a key that can only read it. The pull alerts when it fails or the copy is more than 36 hours old, and Gatus checks that the server answers. On the laptops, `vwbackup` (also in painel) backs the vault up right away: `t14s` makes its copy and the `pi` pulls it.
- **AdGuard Home (`features/adguard.nix`)**, paused: no host lists it. Routing every tailnet device’s DNS through the Pi left them without DNS while the Pi was off.
  DNS on port 53 with the AdGuard DNS filter and AdAway blocklists, forwarding to Quad9 and Cloudflare over DNS-over-HTTPS. Declarative: the Nix file is the whole configuration, while query logs and statistics persist. The admin page listens on port 3000, tailnet only. Gatus, on the monitoring host, checks that it resolves and that it blocks on every host that lists it, and alerts when either fails.
- **Friendly Names (`features/proxy.nix`)**, paused with AdGuard, which resolves the names.
  Caddy on port 80, tailnet only, with one virtual host per service; each service feature adds its own names under `vars.lanDomain` (`lan`). With AdGuard on the same host, every name gets a DNS rewrite to the host’s Tailscale address. Plain HTTP, since tailnet traffic is already encrypted.
- **Containerization & Gaming**:
  - Docker daemon with `docker-compose` and non-root group assignment (`features/docker.nix`).
  - Steam with firewall openings for Remote Play and dedicated servers, plus Wine and winetricks (`features/gaming.nix`).
- **Nix Store Maintenance & nh (`features/core/nix.nix` & `nh.nix`)**:
  Weekly store optimization and garbage collection (`--delete-older-than 7d`), legacy channels disabled, and `nh` pointed at `vars.user.configDir`.

---

## 💻 CLI, Nixvim & User Space

### Declarative Nixvim Editor (`features/nvim`)

Neovim configured declaratively through Nixvim, and set as the default editor with `vi`/`vim`/`vimdiff` aliases:
- **Colorscheme**: Gruvbox.
- **Plugins**:
  - `neo-tree`: File tree sidebar (`<leader>e`).
  - `lualine`: Status line.
  - `bufferline` with `vim-bbye`: Buffer tabs and closing buffers without losing the layout.
  - `web-devicons` and `image`: Icons and inline images.
  - `vim-nix`: Nix syntax highlighting and indentation.
  - `dart-vim-plugin`: Flutter and Dart language support.
- **Keybindings & Options**: Space as leader, split navigation and resizing, buffer and tab management, relative line numbers, persistent undo and clipboard synced with `wl-clipboard`.

### Shell & Prompt (`features/zsh.nix`)

- **Zsh & Oh-My-Zsh**: Autosuggestions, syntax highlighting, the `git` plugin and custom aliases:
  - `nrs`: Rebuild NixOS configuration via `nh os switch`
  - `hms`: Rebuild Home Manager configuration via `nh home switch`
  - `nkcd`: Jump to configuration directory (`~/.config/nix-config`)
  - `ls`: Icons view via `eza --icons=always --no-quotes`
  - `tree`: Tree view via `eza --icons=always --tree --no-quotes`
  - `cat` and `man`: Syntax-highlighted output via `bat`
  - `fwup`: Firmware updates via `firmware-update`
  - `sysup` (a script, not an alias): `git pull --ff-only`, `nh os switch`, `nh home switch` and `firmware-update -y --no-reboot-check`; `sysup all` runs it on every host at once, followed in painel
- **Starship Prompt**: Styled like the Noctalia bar islands: host, directory, Git branch and status, and Nix shell, with command duration and time on the right. Locally the host is a quiet island; over SSH it becomes a solid pill in the host's accent.

### Kitty (`features/desktop/kitty.nix`)

Translucent kitty (`0.9` opacity) with powerline tabs and a cursor trail. `ssh` goes through kitty's ssh kitten, which switches to the remote host's color scheme (matched by name, Tailscale name or Tailscale IP) and restores it on exit.

### Fastfetch & CLI Tools (`features/cli`)

- **Fastfetch (`features/cli/fastfetch.nix`)**: Four cards colored from the Stylix palette with truecolor ANSI escapes:
  - **System**: OS, kernel, uptime, packages, NixOS and Home Manager generations, OS age.
  - **Hardware**: Host, CPU, GPU, RAM, disk, battery.
  - **Desktop & Network**: WM, display, GPU driver, local IP, terminal, shell.
  - **Development**: Editor, Git, terminal font, UI font.
- **CLI Utilities**: `yazi` (file manager), `fzf`, `bat`, `eza`, `jq`, `btop`, `gh`, `git`, archive tools, and toys: `ani-cli`, `cbonsai`, `peaclock`, `pipes` and `cmatrix`.
- **AI Tools (`features/ai.nix`)**: `claude-code` and `opencode`.

### XDG User Directories & MIME Associations (`features/desktop/xdg.nix`)

- **Home Directory Layout**:
  - `~/Documents`, `~/Downloads`, `~/Projects`
  - `~/Media/Music`, `~/Media/Pictures`, `~/Media/Videos`
  - `~/Media/Pictures/Screenshots`, `~/Media/Pictures/Wallpapers`
- **Declarative MIME Types**: Mapped from `vars.defaults`: Web (`google-chrome-stable`), Editor (`nvim`), PDF (`Papers`), Images (`Loupe`), Media (`VLC`) and File Manager (`Nautilus`).
- **Portals**: Desktop portals for Hyprland and GTK (`xdg-desktop-portal-gtk`).

---

## 📂 Directory Layout

```text
.
├── flake.nix                  # Flake entry point: flake-parts, imports everything below
├── vars.nix                   # Values of the typed vars option (user, app defaults, feature sets)
├── features/                  # Features spanning NixOS & Home Manager, chosen by each host
│   ├── core/                  # Boot, locale, user, networking, Nix, nh, nixpkgs, Home Manager basics
│   ├── cli/                   # Command-line tools (fastfetch, eza, fzf, gh, git, yazi)
│   ├── nvim/                  # Nixvim options, key mappings and plugins
│   ├── stylix/                # Gruvbox Dark Hard theming
│   ├── firmware/              # fwupd and the firmware-update script
│   ├── desktop/               # Graphical session: fonts, kitty, default apps, GUI apps
│   ├── hyprland/              # Hyprland, Noctalia, portals, login screen
│   └── *.nix                  # Single-file features (adguard, ai, audio, bluetooth, docker, gaming, github-runners, jellyfin, monitoring + failure-alerts, proxy, vaultwarden + vaultwarden-backup, watchdog, ...)
├── hosts/                     # Each machine: system, display, accent, features, own NixOS module, hardware configuration
│   ├── framework/             # AMD Framework 13 Laptop
│   ├── t14/                   # Lenovo ThinkPad T14 Gen 2 (Intel)
│   ├── t14s/                  # Lenovo ThinkPad T14s (Intel), home server
│   └── pi/                    # Raspberry Pi 4 in an Argon ONE M.2 case, monitoring server
├── modules/flake/             # Flake-level modules: the vars option and the host builder
├── lib/                       # colors.nix: hex to RGB and color mixing helpers
├── overlays/                  # Nixpkgs overlays (stable packages, local packages)
├── pkgs/                      # Custom local package definitions
├── assets/                    # Avatar shown by Noctalia
└── .github/workflows/         # Flake CI on the self-hosted t14s runner
```

---

<div align="center">

*Configured with ❄️ and 💚 by [thiagokimo](https://github.com/thiagokimo)*

</div>
