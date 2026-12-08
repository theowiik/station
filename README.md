# station

My NixOS config for my own gaming desktop.
It's not a general-purpose template.
The hardware, monitors, user name (`theo`), keyboard layout and app picks are all for this one machine and the way I use it.
Feel free to borrow pieces, but don't expect it to work on other hardware as is.

The machine is `station`: Ryzen 7 9800X3D, RTX 3070, with NixOS on its own drive next to Windows.

## Everyday use

| Command | What it does |
|---|---|
| `nix-rebuild` | apply changes from `~/station` (`sudo nixos-rebuild switch --flake ~/station`) |
| `nix-update` | update every flake input (`flake.lock`), then rebuild. Commit `flake.lock` afterwards |
| `nix-update nixpkgs` | update the stable package set, then rebuild |
| `nix-update nixpkgs-unstable` | update `nixpkgs-unstable` (Codex, Claude Code, T3 Code and Wine), then rebuild |
| `nix-help` | list the commands |
| `niri-help [word]` | list niri keybinds, optionally filtered |
| `kitty-help` | kitty keys for tabs, splits and scrollback |

A flake only sees files git knows about, so `git add` new files before rebuilding.

## What's in it

| | |
|---|---|
| Base | NixOS 26.11 with Home Manager, flakes only (no channels). A few fast-moving tools come from nixos-unstable (see `flake.nix`) |
| Desktop | niri with DankMaterialShell (bar, launcher, notifications, lock screen). Hyprland with Waybar and fuzzel as the fallback session. Login with greetd and the Dux greeter |
| GPU | NVIDIA 595 driver with the open kernel modules |
| Gaming | Steam with Proton-GE, gamemode, gamescope, MangoHud, protontricks, controller rules |
| Music | `flstudio` launcher for FL Studio under Wine, with WineASIO for low latency through PipeWire. FL Studio itself is installed by hand (see `modules/nixos/flstudio.nix`) |
| Windows VM | KVM/QEMU with libvirt and virt-manager, TPM 2.0 and UEFI for Windows 11, VirtIO drivers ISO. The VM is created by hand (see `modules/nixos/windows-vm.nix`) |
| Apps | Helium, Bitwarden, Discord, Fluxer, Signal, Element, Spotify, Zed, Krita, Inkscape, Loupe, Nautilus, kitty, DaVinci Resolve, Blender |
| Services | PipeWire, Bluetooth, NetworkManager, Tailscale, Syncthing, Avahi (`station.local`), USB automount, screen sharing portals, Synology shares in `/mnt/syno`, read-only SSH for the NAS's Active Backup for Business (`hosts/station/nas-backup.nix`) |
| Dev tools | zsh with Starship, zoxide, fzf, eza and bat, git, gh, neovim, mise, uv, ripgrep, fd, jq, chafa, make, Docker, nix-ld (for prebuilt binaries like mise's Godot), Claude Code, Codex, T3 Code |
| Theme | Graphite (neutral greys, cornflower blue accent) everywhere, Bibata cursor, Papirus icons, Inter and Victor Mono Nerd Font, `wallpapers/dark-turns.jpg` |
| Upkeep | weekly garbage collection and store optimisation, 10 boot menu entries kept |

## Layout

```
flake.nix                 inputs and the station host
hosts/
  station/                the desktop: monitors, NVIDIA, gaming
modules/
  nixos/                  system modules, each behind a my.<name>.enable switch
    base.nix              Nix settings, garbage collection, boot loader
    locale.nix            time zone, language, keyboard
    user.nix              the user and Home Manager
    theme.nix             palette, fonts, wallpaper, cursor, icons
    desktop/              sessions, login, services, apps
    nvidia.nix  gaming.nix  shell.nix  devtools.nix
  home/                   Home Manager modules, following the same switches
    niri.nix  dms.nix     niri config and DMS settings
    hyprland.nix          Hyprland, Waybar, fuzzel, mako, hyprlock
    theme.nix             GTK, Qt, cursor and icons
    terminal.nix  shell.nix  devtools.nix  desktop.nix
pkgs/helium.nix           Helium browser, wrapping the official AppImage
misc/                     things Nix doesn't set up, one folder per app
  userstyles/             *.user.css for Stylus
wallpapers/
```

## Sessions and keys

Pick niri or Hyprland on the login screen.
It remembers the last choice.
If a session fails, you land back at the login screen.
If the login screen itself fails, press Ctrl+Alt+F2 and log in on the text console.

niri (Super is the Windows key):

| Keys | Action |
|---|---|
| Super+D / Super+Space | app launcher |
| Super+T / Super+Enter | terminal |
| Super+E | file manager |
| Super+N | notifications |
| Super+Alt+V | clipboard history |
| Super+X | power menu |
| Super+Alt+L | lock |
| Ctrl+Shift+Esc | task manager |
| Super+Q | close window |
| Super+O | overview |
| Print | screenshot |
| Super+Shift+/ | all keybinds |
| Super+Shift+E | quit niri |

Hyprland: Super+D launcher, Super+T terminal, Super+E files, Super+Q close, Super+1–0 workspaces, Super+Shift+1–0 move window, Super+F maximize, Super+Shift+F fullscreen, Super+Alt+L lock, Print area screenshot, Super+Shift+E quit.

## Gaming notes

- Proton-GE is under Steam, Properties, Compatibility.
- Launch options: `mangohud %command%`, `gamemoderun %command%`, or both.
- If a fullscreen game misbehaves in niri (cursor escapes, wrong size), run it through gamescope:
  `gamescope -f -W 2560 -H 1440 --force-grab-cursor --backend sdl -- %command%`.

## Rolling back

Every rebuild adds a boot menu entry.
To go back, reboot, press an arrow key in the systemd-boot menu and pick an older generation.
That boots it once.
To make it stick, run `sudo nixos-rebuild switch --rollback`, or revert the change in git and rebuild.

## Reinstalling

NixOS goes on its own drive.
Leave the Windows drive alone.
Secure Boot must be off in the firmware (Del at power on).

1. Boot the NixOS 26.11 ISO (F11 for the boot menu).
   Install with "No desktop", the Swedish keyboard and the user `theo`.
2. Log in on the text console and run:

   ```sh
   nix-shell -p git
   git clone https://github.com/theowiik/station.git ~/station
   cd ~/station
   sudo nixos-generate-config --show-hardware-config > hosts/station/hardware-configuration.nix
   git add hosts/station/hardware-configuration.nix
   sudo NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#station
   ```

3. Commit the new `hardware-configuration.nix` if it changed, then reboot.

