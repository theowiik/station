# zsh as the login shell. Configured by lazyterm (lazyterm/shell.nix).
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.my.shell.enable = lib.mkEnableOption "zsh as the login shell, configured with Home Manager";

  config = lib.mkIf config.my.shell.enable {
    programs.zsh.enable = true;
    users.users.${config.my.user.name}.shell = pkgs.zsh;

    # Completions for system packages, as Home Manager's zsh module asks.
    environment.pathsToLink = [ "/share/zsh" ];
  };
}
