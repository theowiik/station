# Maintenance

- Edit `~/station`, `git add` new files, run `station-rebuild`.
- Check without switching: `nix build ~/station#nixosConfigurations.station.config.system.build.toplevel --no-link`.
- Roll back: pick an older generation at boot, then `sudo nixos-rebuild switch --rollback`.
- Docs: `nix run .#docs-serve`.

## Tests

| Script | |
|---|---|
| `tests/station-vm.sh` | desktop from a fresh clone |
| `tests/linux-vm.sh <distro>` | `hosts/linux.nix` on fedora, ubuntu or arch |

Password: `vm`.

## Reinstall

Boot the NixOS ISO, install without a desktop, then:

```sh
nix-shell -p git
git clone https://github.com/theowiik/station.git ~/station
cd ~/station
sudo nixos-generate-config --show-hardware-config > station/hardware-configuration.nix
git add station/hardware-configuration.nix
sudo NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --flake .#station
```
