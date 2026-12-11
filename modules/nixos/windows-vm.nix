# Windows 11 VM with KVM and libvirt. No GPU passthrough: the 3070 stays on Linux.
#
# Create it once in virt-manager from the Windows 11 ISO: 8-16 GB RAM, 8 CPUs,
# 80+ GB disk, and "Customize configuration before install":
#   Firmware UEFI (secboot), CPU host-passthrough (1 socket, 4 cores, 2 threads),
#   disk bus and NIC VirtIO, plus a CD-ROM with
#   /run/current-system/sw/share/virtio-win/virtio-win.iso
# During install, Load driver from viostor\w11\amd64. Afterwards run
# virtio-win-guest-tools.exe from the CD.
#
# For `win11`, in Windows: set a password, turn on Remote Desktop, and allow
# 60 fps and H.264 4:4:4 in an admin terminal, then restart:
#   reg add "HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations" /v DWMFRAMEINTERVAL /t REG_DWORD /d 15 /f
#   reg add "HKLM\SOFTWARE\Policies\Microsoft\Windows NT\Terminal Services" /v AVC444ModePreferred /t REG_DWORD /d 1 /f
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.windowsVm;

  # The installer needs the drivers on a CD.
  virtioWinIso = pkgs.runCommand "virtio-win-iso" { nativeBuildInputs = [ pkgs.xorriso ]; } ''
    mkdir -p $out/share/virtio-win
    xorriso -as mkisofs -quiet -J -R -V VIRTIO-WIN \
      -o $out/share/virtio-win/virtio-win.iso ${pkgs.virtio-win}
  '';

  # `win11`: starts the VM and connects over RDP, much smoother than SPICE.
  win11 = pkgs.writeShellApplication {
    name = "win11";
    runtimeInputs = [
      config.virtualisation.libvirtd.package
      pkgs.freerdp
      pkgs.libnotify
      pkgs.netcat
    ];
    text = ''
      vm=win11
      virsh() { command virsh -c qemu:///system "$@"; }

      fail() {
        echo "$2" >&2
        notify-send --app-name="Windows 11" "$1" "$2" || true
        exit 1
      }

      if ! virsh dominfo "$vm" >/dev/null 2>&1; then
        fail "Windows 11 is not installed" \
          "There is no '$vm' VM on this computer. Create it first; the steps are at the top of modules/nixos/windows-vm.nix."
      fi

      if [ "$(virsh domstate "$vm")" != running ]; then
        virsh start "$vm" >/dev/null
      fi

      ip=""
      for _ in $(seq 1 90); do
        ip=$(virsh domifaddr "$vm" | awk '/ipv4/ { sub(/\/.*/, "", $4); print $4; exit }')
        if [ -n "$ip" ] && nc -z -w 1 "$ip" 3389; then
          break
        fi
        ip=""
        sleep 1
      done
      if [ -z "$ip" ]; then
        fail "Could not connect" \
          "Windows did not answer on Remote Desktop. Is Remote Desktop turned on in Windows?"
      fi

      exec sdl-freerdp /v:"$ip" /u:${config.my.user.name} /cert:tofu \
        /f /gfx:AVC444 /network:lan /dynamic-resolution \
        +clipboard /sound /microphone "$@"
    '';
  };

  win11Desktop = pkgs.makeDesktopItem {
    name = "win11";
    desktopName = "Windows 11";
    comment = "Start the Windows 11 VM and connect with Remote Desktop";
    exec = "win11";
    icon = "computer";
    categories = [
      "System"
      "Emulator"
    ];
  };
in
{
  options.my.windowsVm.enable = lib.mkEnableOption "KVM/QEMU with libvirt and virt-manager, set up for a Windows 11 VM";

  config = lib.mkIf cfg.enable {
    virtualisation.libvirtd = {
      enable = true;
      # TPM 2.0 for Windows 11.
      qemu.swtpm.enable = true;
    };

    programs.virt-manager.enable = true;

    virtualisation.spiceUSBRedirection.enable = true;

    users.users.${config.my.user.name}.extraGroups = [ "libvirtd" ];

    environment.systemPackages = [
      virtioWinIso
      win11
      win11Desktop
    ];
    environment.pathsToLink = [ "/share/virtio-win" ];
  };
}
