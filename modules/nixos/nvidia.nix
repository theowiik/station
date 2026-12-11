# NVIDIA driver for Wayland.
{ config, lib, ... }:
let
  cfg = config.my.nvidia;
in
{
  options.my.nvidia = {
    enable = lib.mkEnableOption "the proprietary NVIDIA driver";

    powerManagement = lib.mkEnableOption ''
      NVIDIA suspend support: the driver saves video memory before suspend
      and restores it on resume (hardware.nvidia.powerManagement). Leave it
      off until suspend has been tested on the machine
    '';
  };

  config = lib.mkIf cfg.enable {
    services.xserver.videoDrivers = [ "nvidia" ];

    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    hardware.nvidia = {
      branch = "stable";

      # Recommended for Turing and newer; must be set since driver 560.
      open = true;

      modesetting.enable = true;

      powerManagement.enable = cfg.powerManagement;

      nvidiaSettings = true;
    };

    # Only loaded automatically with an X server.
    boot.kernelModules = [
      "nvidia"
      "nvidia_modeset"
      "nvidia_drm"
    ];

    environment.sessionVariables = {
      LIBVA_DRIVER_NAME = "nvidia";
      NVD_BACKEND = "direct";
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    };

    # Otherwise niri can hold about 1 GiB of VRAM (niri wiki, "Nvidia").
    environment.etc."nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text =
      builtins.toJSON {
        rules = [
          {
            pattern = {
              feature = "procname";
              matches = "niri";
            };
            profile = "Limit Free Buffer Pool On Wayland Compositors";
          }
        ];
        profiles = [
          {
            name = "Limit Free Buffer Pool On Wayland Compositors";
            settings = [
              {
                key = "GLVidHeapReuseRatio";
                value = 0;
              }
            ];
          }
        ];
      };

    my.unfreePackages = [
      "nvidia-x11"
      "nvidia-settings"
    ];
  };
}
