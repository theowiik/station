# The other Linux computer (not NixOS): lazyterm and the station commands, with
# standalone Home Manager.
{
  imports = [ ../shared/station.nix ];

  home.username = "theo";
  home.homeDirectory = "/home/theo";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  # Paths, fonts and GPU drivers for Nix programs on another distro.
  # kitty needs the GPU part: the first switch prints a `sudo ...non-nixos-gpu-setup` line to run.
  targets.genericLinux.enable = true;
  fonts.fontconfig.enable = true;

  lazyterm.shell.enable = true;
  lazyterm.terminal.enable = true;
  my.station.switchCommand = "home-manager switch --flake ~/station#linux";
}
