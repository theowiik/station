# Shares on the Synology NAS (syno.local, on the home network), mounted at
# /mnt/syno/<share>.
#
# Each share connects the first time something opens its folder and
# disconnects after 10 idle minutes, so an offline NAS never holds up boot.
# Files show up as owned by the main user.
#
# The passwords are not in this repo. Each Synology account in `accounts`
# below has a root-only file on this machine, created once with:
#
#   sudo install -m 600 /dev/null /etc/nixos/syno-credentials
#   sudoedit /etc/nixos/syno-credentials
#
# containing the single line `password=<that account's password>`.
{ config, lib, ... }:
let
  host = "syno.local";

  # Synology accounts and their credentials files.
  accounts = {
    theo = "/etc/nixos/syno-credentials";
    goblin = "/etc/nixos/syno-credentials-goblin";
  };

  # Add more shares here, as share = account.
  shareAccounts = {
    theo = "theo";
    theo-backups = "theo";
    wiik = "theo";
    media = "theo";
    grengoblins = "goblin";
  };
  shares = lib.attrNames shareAccounts;

  user = config.my.user.name;
in
{
  fileSystems = lib.listToAttrs (
    map (
      share:
      lib.nameValuePair "/mnt/syno/${share}" {
        device = "//${host}/${share}";
        fsType = "cifs";
        options = [
          "username=${shareAccounts.${share}}"
          "credentials=${accounts.${shareAccounts.${share}}}"
          "uid=${user}"
          "gid=users"
          "vers=3"
          # Mount on first access, unmount when idle, never block boot.
          "noauto"
          "x-systemd.automount"
          "x-systemd.idle-timeout=600"
          "x-systemd.mount-timeout=15s"
          "_netdev"
          "nofail"
        ];
      }
    ) shares
  );

  # One sidebar entry per share in Nautilus and the GTK file chooser. Home
  # Manager owns this bookmarks file, so bookmarks added in Nautilus itself
  # are not kept; add them here instead.
  home-manager.users.${user}.gtk.gtk3.bookmarks = map (
    share: "file:///mnt/syno/${share} syno ${share}"
  ) shares;
}
