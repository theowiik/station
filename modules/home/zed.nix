# Zed editor with declarative settings, colors and fonts from my.theme (the
# theme itself is in zed-theme.nix). Home Manager merges these settings into
# settings.json on every rebuild, so settings changed in Zed's UI are kept
# unless they are set here.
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
  # nixpkgs names the CLI `zeditor`; add `zed` like on other systems.
  home.packages = [
    (pkgs.runCommand "zed-alias" { } ''
      mkdir -p $out/bin
      ln -s ${lib.getExe' config.programs.zed-editor.package "zeditor"} $out/bin/zed
    '')
  ];

  programs.zed-editor = {
    enable = true;
    # Written to ~/.config/zed/themes/station.json.
    themes.station = import ./zed-theme.nix theme;
    # Downloaded by Zed from its extension registry on first start, not by
    # Nix, so the version is not pinned. Zed keeps it updated.
    extensions = [ "jetbrains-new-ui-icons" ];
    userSettings = {
      theme = theme.name;
      icon_theme = "JetBrains New UI Icons (Dark)";
      ui_font_family = theme.fonts.sans.name;
      buffer_font_family = theme.fonts.mono.name;
      terminal.font_family = theme.fonts.mono.name;
      disable_ai = true; # hides the agent panel, edit predictions and other AI features
      debugger.button = false;
      suggest_extensions = false; # no "install extension X?" prompts when opening files
      # Zed has no switch that turns collaboration off; this hides it all.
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
