# Steam and gaming tools.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.gaming;
in
{
  options.my.gaming = {
    enable = lib.mkEnableOption "Steam with Proton-GE, gamemode, gamescope, MangoHud and protontricks";

    steamDisableGpuCompositing = lib.mkEnableOption ''
      Steam's -cef-disable-gpu-compositing argument, the known workaround for
      a black Steam window under xwayland-satellite (niri). Only turn it on if
      the Steam window is black
    '';
  };

  config = lib.mkIf cfg.enable {
    programs.steam = {
      enable = true;

      # Fixes a black Steam window under xwayland-satellite on some systems.
      package = lib.mkIf cfg.steamDisableGpuCompositing (
        pkgs.steam.override { extraArgs = "-cef-disable-gpu-compositing"; }
      );

      remotePlay.openFirewall = true;
      extraCompatPackages = [ pkgs.proton-ge-bin ];
      protontricks.enable = true;
    };

    programs.gamemode.enable = true;
    programs.gamescope.enable = true;
    environment.systemPackages = [ pkgs.mangohud ];

    # Controller udev rules; game-devices-udev-rules needs uinput.
    hardware.steam-hardware.enable = true;
    hardware.uinput.enable = true;
    services.udev.packages = [ pkgs.game-devices-udev-rules ];

    # Kernel-level mouse accel, so niri stays on "flat". Try values with
    # `maccel tui`, then put them here.
    hardware.maccel = {
      enable = true;
      enableCli = true;
      parameters = {
        # 1x below the offset, then a smooth rise to the limit.
        mode = "natural";
        sensMultiplier = 1.0;
        inputDpi = 800.0;
        # Where accel starts, in counts/ms at 1000 DPI (15 is about 38 cm/s).
        offset = 15.0;
        decayRate = 0.1;
        # Brings a CS2 180 (0.42 sens, 800 DPI) from 62 cm to about 21 cm.
        limit = 3.0;
      };
    };

    # gamemode can change the CPU governor; maccel runs without sudo.
    users.users.${config.my.user.name}.extraGroups = [
      "gamemode"
      "maccel"
    ];

    my.unfreePackages = [
      "steam"
      "steam-unwrapped"
      "steam-run"
    ];
  };
}
