# Other machines

`hosts/mac.nix` and `hosts/linux.nix`: lazyterm plus the `station-*` commands.

1. Install Nix with flakes.
2. `git clone https://github.com/theowiik/station.git ~/station`
3. `nix run home-manager -- switch --flake ~/station#mac` (or `#linux`)

## Linux

On Linux without NixOS:

- Set `targets.genericLinux.enable = true;` (`hosts/linux.nix` does).
- Use the distro's zsh as login shell: `chsh -s /usr/bin/zsh`.
- Run the `non-nixos-gpu-setup` command the first switch prints, for kitty.
