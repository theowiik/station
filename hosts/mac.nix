# The Mac: lazyterm and the station commands, with standalone Home Manager.
{
  imports = [ ../shared/station.nix ];

  home.username = "theo";
  home.homeDirectory = "/Users/theo";
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  lazyterm.shell.enable = true;
  lazyterm.terminal.enable = true;
  my.station.switchCommand = "home-manager switch --flake ~/station#mac";
}
