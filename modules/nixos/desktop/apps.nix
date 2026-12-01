# Apps every desktop gets: browsers, password manager, Discord, Signal, WhatsApp, Spotify, Notion, Krita, Inkscape, image viewer, file manager
# and small GUI tools.
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.my.desktop.enable {
  programs.localsend.enable = true;

  environment.systemPackages = with pkgs; [
    (callPackage ../../../pkgs/helium.nix { }) # browser, wraps the official AppImage
    # Notion has no Linux app, so this opens the Notion web app as a window in
    # Helium (no tabs or address bar). The icon comes from Papirus.
    (makeDesktopItem {
      name = "notion";
      desktopName = "Notion";
      comment = "Notes, docs and wikis";
      exec = "helium --app=https://app.notion.com";
      icon = "notion";
      categories = [ "Office" ];
    })
    # WhatsApp has no Linux app either, so the same trick for WhatsApp Web.
    (makeDesktopItem {
      name = "whatsapp";
      desktopName = "WhatsApp";
      comment = "Messaging";
      exec = "helium --app=https://web.whatsapp.com";
      icon = "whatsapp";
      categories = [ "Network" ];
    })
    mullvad-browser # privacy browser (Tor Browser without Tor)
    bitwarden-desktop # password manager
    discord
    signal-desktop # messaging
    spotify
    krita # painting
    inkscape # vector graphics
    celluloid # video player, a GTK front end for mpv; the default for video
    loupe # image viewer (GNOME Image Viewer); the default for images
    nautilus # file manager, also the file chooser of the GNOME portal
    file-roller # archives
    pavucontrol # volume control
    networkmanagerapplet # nm-connection-editor; the tray applet runs only in Hyprland
    wl-clipboard
    grim # screenshots in Hyprland (niri has its own)
    slurp
    playerctl # media keys
    libnotify # notify-send
  ];

  networking.firewall.allowedTCPPorts = [ 57621 ];
  networking.firewall.allowedUDPPorts = [ 57621 ];

  my.unfreePackages = [
    "discord"
    "spotify"
  ];
}
