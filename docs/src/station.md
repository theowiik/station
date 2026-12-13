# Desktop

`station/default.nix` turns modules on:

| Option | |
|---|---|
| `my.desktop.enable` | niri, DankMaterialShell, greeter, apps |
| `my.nvidia.enable` | NVIDIA driver |
| `my.gaming.enable` | Steam, Proton-GE, gamemode, gamescope, MangoHud |
| `my.flstudio.enable` | FL Studio under Wine |
| `my.windowsVm.enable` | Windows VM with libvirt |
| `my.shell.enable` | zsh with lazyterm |
| `my.devtools.enable` | Docker, nix-ld, dev tools |

`base.nix`, `locale.nix` and `user.nix` are always on.
Home Manager modules in `station/home/` follow these switches.

Also in `station/`:

- `nas.nix`: Synology shares at `/mnt/syno`.
- `nas-backup.nix`: read-only backups pulled by the NAS.
- `vm.nix`: settings for the test VM only.
