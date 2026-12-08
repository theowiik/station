# Wayland sessions, the login screen and the desktop shell.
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
  # Niri from nixpkgs. The module also sets up what the niri wiki asks for:
  # xdg-desktop-portal-gnome (screen sharing) and -gtk (fallback), with
  # Nautilus as the file chooser, gnome-keyring for the Secret portal, polkit
  # and dconf. The polkit agent comes from DMS.
  programs.niri.enable = true;

  # Niri starts xwayland-satellite on demand for X11 apps (Steam, most games)
  # as soon as it is on PATH (niri 25.08 or newer, xwayland-satellite 0.7 or
  # newer). Niri also sets DISPLAY itself, so nothing in this repo sets it.
  environment.systemPackages = [ pkgs.xwayland-satellite ];

  # DankMaterialShell: bar, launcher, notifications, control center, lock
  # screen, wallpaper, and the polkit, Bluetooth pairing and network secret
  # agents. It runs only in the niri session: the service is wanted by
  # niri.service, the declarative form of the upstream instruction
  # `systemctl --user add-wants niri.service dms`.
  programs.dux-shell = {
    enable = true;
    systemd.target = "niri.service";
    # No matugen, so DMS does not write theme files for other apps. Those are
    # themed from my.theme by Home Manager (modules/home/theme.nix).
    excludePackages = [ pkgs.matugen ];
  };

  # The power profile switch in the DMS control center. DMS turned this on by
  # itself before it was renamed to Dux Shell (NixOS 26.11).
  services.power-profiles-daemon.enable = true;

  environment.sessionVariables = {
    # Electron and Chromium apps (Discord) run as native Wayland clients.
    NIXOS_OZONE_WL = "1";
    # The same cursor and Qt theme in every app.
    XCURSOR_THEME = theme.cursor.name;
    XCURSOR_SIZE = toString theme.cursor.size;
    # qt6ct answers to this name too, so it covers Qt 5 and Qt 6 apps.
    QT_QPA_PLATFORMTHEME = "qt5ct";
  };

  # Text login screen: greetd with a small greeter of my own
  # (pkgs/station-greeter) that shows a spinning smiley, "login:" with my user
  # name filled in and "password:", and starts niri. It needs no GPU
  # acceleration, so it works even if niri does not.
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

  # The text consoles and the login screen use the theme palette. Order:
  # black, red, green, yellow, blue, magenta, cyan, white, then the bright
  # versions. Color 0 is the background and color 7 the text. The background
  # is pure black, like the login screen. It has to be set from boot: the
  # console never redraws the strip below the last text row.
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
