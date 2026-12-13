# Layout

```
station/    NixOS desktop
  nixos/    system modules
  home/     Home Manager modules
  pkgs/     packages not in nixpkgs
hosts/      Mac and Linux, standalone Home Manager
lazyterm/   terminal setup
shared/     theme, wallpapers, station-* commands
tests/      throwaway VMs
docs/       this site
extras/     things Nix doesn't manage
```

`lazyterm/` only depends on `shared/theme.nix`.
Anything about `~/station` goes in `shared/station.nix` or `station/`.

## Flake outputs

| Output | |
|---|---|
| `nixosConfigurations.station` | desktop |
| `homeConfigurations.mac` | Mac |
| `homeConfigurations.linux` | other Linux |
| `homeModules.lazyterm` | lazyterm alone |
| `packages.x86_64-linux.docs` | this site |
| `packages.x86_64-linux.docs-serve` | preview this site |
