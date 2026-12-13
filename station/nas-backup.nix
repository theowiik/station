# Synology Active Backup for Business pulls backups over SSH as root.
# The key only allows rsync in sender mode, run as abb-backup, which can read
# everything but write nothing. ABB passes paths inside the rsync protocol, so
# rrsync can't be used. Logged as `journalctl -t abb-rrsync`.
{ pkgs, ... }:
let
  nasAddress = "192.168.0.217";

  nasKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBe0n1WDK2UVsX5vHRtCz7nYMDoF4GY1FIWnUVmLiZ6I syno-abb-backup";

  readOnlyRsync = pkgs.writeShellScript "abb-rrsync" ''
    set -f
    ${pkgs.util-linux}/bin/logger -t abb-rrsync "cmd: $SSH_ORIGINAL_COMMAND"
    case "$SSH_ORIGINAL_COMMAND" in
      "rsync --server --sender "*) ;;
      *) echo "only rsync reads are allowed" >&2; exit 1 ;;
    esac
    case "$SSH_ORIGINAL_COMMAND" in
      *[\;\&\|\`\$\<\>]*) echo "bad characters" >&2; exit 1 ;;
    esac
    set -- $SSH_ORIGINAL_COMMAND
    shift
    cd /
    exec ${pkgs.util-linux}/bin/setpriv --reuid=abb-backup --regid=abb-backup --clear-groups \
      --inh-caps=-all,+dac_read_search --ambient-caps=-all,+dac_read_search \
      --bounding-set=-all,+dac_read_search --no-new-privs \
      -- ${pkgs.rsync}/bin/rsync "$@"
  '';
in
{
  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "forced-commands-only";
    };
  };

  users.users.root.openssh.authorizedKeys.keys = [
    ''command="${readOnlyRsync}",restrict ${nasKey}''
  ];

  users.users.abb-backup = {
    isSystemUser = true;
    group = "abb-backup";
  };
  users.groups.abb-backup = { };

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${nasAddress} --dport 22 -j nixos-fw-accept
  '';
  networking.firewall.extraStopCommands = ''
    iptables -D nixos-fw -p tcp -s ${nasAddress} --dport 22 -j nixos-fw-accept || true
  '';
}
