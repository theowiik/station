# Passes the NixOS settings on to lazyterm and the station commands.
{ osConfig, ... }:
{
  imports = [ ../../shared/station.nix ];

  my.theme = osConfig.my.theme;

  lazyterm.shell.enable = osConfig.my.shell.enable;
  lazyterm.terminal.enable = osConfig.my.desktop.enable;

  my.station.switchCommand = "sudo nixos-rebuild switch --flake ~/station";
}
