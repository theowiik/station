{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.my.desktop.enable {
  programs.localsend.enable = true;

  environment.systemPackages = with pkgs; [
    (callPackage ../../../pkgs/helium.nix { })
    # No Linux apps for Notion and WhatsApp, so web app windows in Helium.
    (makeDesktopItem {
      name = "notion";
      desktopName = "Notion";
      comment = "Notes, docs and wikis";
      exec = "helium --app=https://app.notion.com";
      icon = "notion";
      categories = [ "Office" ];
    })
    (makeDesktopItem {
      name = "whatsapp";
      desktopName = "WhatsApp";
      comment = "Messaging";
      exec = "helium --app=https://web.whatsapp.com";
      icon = "whatsapp";
      categories = [ "Network" ];
    })
    mullvad-browser
    bitwarden-desktop
    discord
    fluxer-bin
    signal-desktop
    # Electron doesn't detect a keyring on niri and won't open its database.
    (element-desktop.override { commandLineArgs = "--password-store=gnome-libsecret"; })
    spotify
    krita
    inkscape
    celluloid
    loupe
    nautilus
    file-roller
    pavucontrol
    networkmanagerapplet
    wl-clipboard
    playerctl
    libnotify
  ];

  networking.firewall.allowedTCPPorts = [ 57621 ];
  networking.firewall.allowedUDPPorts = [ 57621 ];

  my.unfreePackages = [
    "discord"
    "discord-unwrapped"
    "spotify"
  ];
}
