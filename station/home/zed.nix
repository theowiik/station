# Zed. Settings changed in its UI are kept unless they're set here.
{
  config,
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  theme = osConfig.my.theme;
in
lib.mkIf osConfig.my.desktop.enable {
  # nixpkgs calls the CLI `zeditor`.
  home.packages = [
    (pkgs.runCommand "zed-alias" { } ''
      mkdir -p $out/bin
      ln -s ${lib.getExe' config.programs.zed-editor.package "zeditor"} $out/bin/zed
    '')
  ];

  programs.zed-editor = {
    enable = true;
    themes.station = import ./zed-theme.nix theme;
    # Installed by Zed, not Nix.
    extensions = [ "jetbrains-new-ui-icons" ];
    userSettings = {
      theme = theme.name;
      icon_theme = "JetBrains New UI Icons (Dark)";
      ui_font_family = theme.fonts.sans.name;
      buffer_font_family = theme.fonts.mono.name;
      terminal.font_family = theme.fonts.mono.name;
      disable_ai = true;
      debugger.button = false;
      suggest_extensions = false;
      # No switch turns collaboration off, so hide it.
      collaboration_panel.button = false;
      show_call_status_icon = false;
      calls.mute_on_join = true;
      title_bar = {
        show_sign_in = false;
        show_user_picture = false;
        show_onboarding_banner = false;
      };
      telemetry = {
        metrics = false;
        diagnostics = false;
      };
    };
  };
}
