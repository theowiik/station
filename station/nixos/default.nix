# base, locale, user and theme apply everywhere; the rest is behind my.<name>.enable.
{
  imports = [
    ./base.nix
    ./locale.nix
    ./user.nix
    ../../shared/theme.nix
    ./desktop
    ./nvidia.nix
    ./gaming.nix
    ./flstudio.nix
    ./windows-vm.nix
    ./shell.nix
    ./devtools.nix
  ];
}
