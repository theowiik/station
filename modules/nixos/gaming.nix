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

      # NOTE: on some systems the Steam window is completely black under
      # xwayland-satellite, which is how niri runs X11 apps. The known
      # workaround is Steam's -cef-disable-gpu-compositing argument (the same
      # as turning off GPU accelerated rendering in web views in Steam's
      # settings). It is only applied when my.gaming.steamDisableGpuCompositing
      # is set in the host file.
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

    # Controllers. Steam's own udev rules (programs.steam turns these on too)
    # cover Valve hardware and many pads; game-devices-udev-rules adds rules
    # for common PlayStation, Xbox, Nintendo and 8BitDo controllers and more.
    # Those rules need the uinput module.
    hardware.steam-hardware.enable = true;
    hardware.uinput.enable = true;
    services.udev.packages = [ pkgs.game-devices-udev-rules ];

    # Mouse acceleration curve (maccel). It runs in the kernel, below the
    # compositor, so niri and Hyprland keep their accel profile on "flat".
    # Try values live with `maccel tui` (lost on reboot), then put them here.
    hardware.maccel = {
      enable = true;
      enableCli = true;
      parameters = {
        # Natural: 1x below the offset, then a smooth rise towards the limit,
        # so slow aim stays precise and fast flicks go further.
        mode = "natural";
        sensMultiplier = 1.0;
        inputDpi = 800.0;
        # Input speed where acceleration starts, flat 1x below it. In counts/ms
        # at 1000 DPI, so 1.0 is about 2.54 cm/s; 15 is about 38 cm/s.
        offset = 15.0;
        decayRate = 0.1; # how quickly it reaches the limit
        # Max multiplier, reached on fast flicks. CS2 at 0.42 sens and 800 DPI
        # is about 124 cm/360 (62 cm per 180); 3x brings a 180 to about 21 cm.
        limit = 3.0;
      };
    };

    # gamemode's polkit rules let this group change the CPU governor.
    # The maccel group lets maccel tui and maccel set run without sudo.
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
