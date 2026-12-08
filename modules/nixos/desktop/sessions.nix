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

  # Hyprland from nixpkgs as the fallback session, started directly (no
  # UWSM). The module adds xdg-desktop-portal-hyprland for screen sharing.
  programs.hyprland.enable = true;
  programs.hyprlock.enable = true;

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
    # The same cursor and Qt theme in both sessions and in every app.
    XCURSOR_THEME = theme.cursor.name;
    XCURSOR_SIZE = toString theme.cursor.size;
    # qt6ct answers to this name too, so it covers Qt 5 and Qt 6 apps.
    QT_QPA_PLATFORMTHEME = "qt5ct";
  };

  # Graphical login screen (Dux greeter on greetd), running in its own niri
  # instance with the same monitor layout as the session, so it fills every
  # monitor at its own resolution. If niri ever fails to start, log in on a
  # text console instead (Ctrl+Alt+F2).
  services.displayManager.dux-greeter = {
    enable = true;
    compositor.name = "niri";
    compositor.customConfig = ''
      input {
          keyboard {
              xkb {
                  layout "${config.my.locale.keyboardLayout}"
              }
              numlock
          }
      }

      ${cfg.niri.outputs}

      ${lib.optionalString (cfg.niri.renderDevice != null) ''
        debug {
            render-drm-device "${cfg.niri.renderDevice}"
        }
      ''}

      hotkey-overlay {
          skip-at-startup
      }
    '';
    # Copy my DMS settings and wallpaper so the greeter looks like the desktop.
    configHome = config.users.users.${config.my.user.name}.home;
  };
  services.displayManager.defaultSession = cfg.defaultSession;

  # The text consoles use the theme palette. Order:
  # black, red, green, yellow, blue, magenta, cyan, white, then the bright
  # versions. Color 0 is the background and color 7 the text.
  console.colors =
    with theme.palette;
    map (lib.removePrefix "#") [
      base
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
