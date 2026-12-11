# USB automount, user folders and default apps.
{ lib, osConfig, ... }:
let
  # Hide a system XDG autostart entry for this user.
  hideAutostart = file: {
    "autostart/${file}".text = ''
      [Desktop Entry]
      Type=Application
      Name=${file}
      Hidden=true
    '';
  };

  videoTypes = [
    "video/mp4"
    "video/x-matroska"
    "video/webm"
    "video/x-msvideo"
    "video/quicktime"
    "video/mpeg"
    "video/x-flv"
    "video/x-ms-wmv"
    "video/ogg"
    "video/3gpp"
    "video/mp2t"
    "video/x-m4v"
  ];

  imageTypes = [
    "image/png"
    "image/jpeg"
    "image/gif"
    "image/webp"
    "image/avif"
    "image/heic"
    "image/jxl"
    "image/bmp"
    "image/tiff"
    "image/svg+xml"
  ];
in
lib.mkIf osConfig.my.desktop.enable {
  # No tray: it would wait for a tray.target neither session starts.
  services.udiskie = {
    enable = true;
    automount = true;
    notify = true;
    tray = "never";
  };

  # DMS already handles network and Bluetooth, so hide their applets.
  xdg.configFile = hideAutostart "nm-applet.desktop" // hideAutostart "blueman.desktop";

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "helium.desktop";
      "x-scheme-handler/http" = "helium.desktop";
      "x-scheme-handler/https" = "helium.desktop";
      "inode/directory" = "org.gnome.Nautilus.desktop";
    }
    // lib.genAttrs videoTypes (_: "io.github.celluloid_player.Celluloid.desktop")
    // lib.genAttrs imageTypes (_: "org.gnome.Loupe.desktop");
  };
}
