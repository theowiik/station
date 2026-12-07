# Lets the Synology NAS back this machine up with Active Backup for Business.
#
# The NAS pulls: it logs in here over SSH as root with its own key and runs
# rsync. This machine never gets any access to the NAS.
#
# The key can only read. Its forced command allows nothing but rsync in sender
# mode, run as abb-backup, a user that can read every file
# (CAP_DAC_READ_SEARCH) but write none. ABB sends paths and options inside the
# rsync protocol (-s), so rrsync cannot be used.
#
# SSH is only open to the NAS, and only with keys. Every command the key runs
# is logged: `journalctl -t abb-rrsync`.
{ pkgs, ... }:
let
  nasAddress = "192.168.0.217";

  # Public half of the key ABB uses. The private half is uploaded in ABB.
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
    # Opened below for the NAS only.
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
