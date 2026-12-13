# Synology shares at /mnt/syno/<share>, mounted on first access.
# Passwords live in root-only files, one per account, with one line:
# `password=<password>`. Create with `sudo install -m 600 /dev/null <file>`.
{ config, lib, ... }:
let
  host = "syno.local";

  accounts = {
    theo = "/etc/nixos/syno-credentials";
    goblin = "/etc/nixos/syno-credentials-goblin";
  };

  # share = account
  shareAccounts = {
    theo = "theo";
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

  # Nautilus bookmarks added in its UI aren't kept; add them here.
  home-manager.users.${user}.gtk.gtk3.bookmarks = map (
    share: "file:///mnt/syno/${share} syno ${share}"
  ) shares;
}
