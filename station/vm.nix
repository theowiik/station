# Throwaway VM of this host, for checking the config builds and boots from a
# clean clone. Only used by `tests/station-vm.sh` (nixos-rebuild build-vm); the real
# system ignores everything here.
{ config, lib, ... }:
{
  virtualisation.vmVariant = {
    virtualisation = {
      memorySize = 8192;
      cores = 4;
      diskSize = 20480;
      # niri needs OpenGL.
      qemu.options = [
        "-device virtio-vga-gl"
        "-display gtk,gl=on"
      ];
    };

    my.nvidia.enable = lib.mkForce false;

    # Not a secret: the VM is local and deleted after use.
    users.users.${config.my.user.name}.initialPassword = "vm";
  };
}
