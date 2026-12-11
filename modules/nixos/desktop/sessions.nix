# Wayland session, login screen and desktop shell.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.desktop;
  theme = config.my.theme;
in
lib.mkIf cfg.enable {
  programs.niri.enable = true;

  # niri starts it on demand for X11 apps.
  environment.systemPackages = [ pkgs.xwayland-satellite ];

  # DMS, only in the niri session.
  programs.dux-shell = {
    enable = true;
    systemd.target = "niri.service";
    # Theming comes from my.theme instead.
    excludePackages = [ pkgs.matugen ];
  };

  # The power profile switch in DMS.
  services.power-profiles-daemon.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
    XCURSOR_THEME = theme.cursor.name;
    XCURSOR_SIZE = toString theme.cursor.size;
    # qt6ct answers to this too.
    QT_QPA_PLATFORMTHEME = "qt5ct";
  };

  # Text greeter, so login works even if niri doesn't.
  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings.default_session = {
      user = "greeter";
      command = lib.escapeShellArgs [
        (lib.getExe (pkgs.callPackage ../../../pkgs/station-greeter { }))
        config.my.user.name
        (lib.getExe' config.programs.niri.package "niri-session")
      ];
    };
  };

  # Color 0 is the background, 7 the text. Must be set from boot, since the
  # console never redraws the strip below the last row.
  console.colors =
    with theme.palette;
    map (lib.removePrefix "#") [
      "#000000"
      red
      green
      yellow
      cornflower
      mauve
      teal
      text
      surface2
      red
      green
      yellow
      lavender
      mauve
      teal
      subtext0
    ];
}
