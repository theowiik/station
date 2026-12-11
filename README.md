<p align="center"><img src="docs/station.svg" width="96" alt="Station, a blue pixel-art smiley"></p>

# station

NixOS config for my desktop: Ryzen 7 9800X3D, RTX 3070, next to Windows on its own drive.
The smiley is Station.

## Commands

| Command | What it does |
|---|---|
| `nix-rebuild` | apply changes from `~/station` |
| `nix-update [input]` | update flake inputs, then rebuild |
| `nix-help` | list the commands |
| `niri-help [word]` | niri keybinds |
| `kitty-help` | kitty keys |
| `station` | Station, spinning |

`git add` new files before rebuilding, or the flake won't see them.

## What's in it

| | |
|---|---|
| Base | NixOS 26.11, Home Manager, flakes. Fast-moving tools from unstable |
| Desktop | niri, DankMaterialShell, greetd with my own greeter |
| GPU | NVIDIA 595, open kernel modules |
| Gaming | Steam, Proton-GE, gamemode, gamescope, MangoHud |
| Music | FL Studio under Wine with WineASIO (`modules/nixos/flstudio.nix`) |
| Windows VM | KVM/QEMU, libvirt, TPM and UEFI (`modules/nixos/windows-vm.nix`) |
| Apps | Helium, Bitwarden, Discord, Signal, Spotify, Zed, Krita, Blender, DaVinci Resolve |
| Services | PipeWire, Tailscale, Syncthing, Synology shares in `/mnt/syno`, NAS backups |
| Shell | zsh, Starship, kitty, zoxide, fzf, eza, bat, mise, uv, Docker |
| Theme | Graphite (greys, cornflower accent), Inter, Dank Mono Nerd Font |

## Layout

```
flake.nix               inputs and the station host
hosts/station/          hardware, monitors, NAS
modules/nixos/          system modules, each behind my.<name>.enable
modules/home/           Home Manager modules
pkgs/                   Helium, the greeter, DMS plugins
docs/station.svg        Station, drawn by modules/home/station-smiley.py
misc/                   things Nix doesn't set up
wallpapers/
```

## Keys

Super is the Windows key.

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

## Gaming

- Launch options: `mangohud %command%`, `gamemoderun %command%`, or both.
- If a fullscreen game misbehaves, use gamescope:
  `gamescope -f -W 2560 -H 1440 --force-grab-cursor --backend sdl -- %command%`.

## Rolling back

Pick an older generation in the boot menu.
To keep it, run `sudo nixos-rebuild switch --rollback`.

## Reinstalling

Secure Boot off (Del at power on), then boot the NixOS 26.11 ISO (F11).
Install with "No desktop", the Swedish keyboard and the user `theo`, on the NixOS drive.
Then:

```sh
nix-shell -p git
git clone https://github.com/theowiik/station.git ~/station
cd ~/station
sudo nixos-generate-config --show-hardware-config > hosts/station/hardware-configuration.nix
git add hosts/station/hardware-configuration.nix
sudo NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#station
```

Commit `hardware-configuration.nix` if it changed, then reboot.
