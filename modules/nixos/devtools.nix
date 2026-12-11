# Docker and nix-ld. The tools themselves are in modules/home/devtools.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.my.devtools.enable = lib.mkEnableOption "command line development tools (git, neovim, search and Nix tools, Docker, nix-ld)";

  config = lib.mkIf config.my.devtools.enable {
    # Installed by modules/home/devtools.nix, which uses the system pkgs.
    my.unfreePackages = [ "claude-code" ];

    # Starts on first use and prunes weekly.
    virtualisation.docker = {
      enable = true;
      enableOnBoot = false;
      autoPrune.enable = true;
    };

    # Effectively root access.
    users.users.${config.my.user.name}.extraGroups = [ "docker" ];

    # ESP32 boards (vendor 303a) for the logged-in user. uaccess only works in a
    # file sorted before 73-seat-late.rules, so not services.udev.extraRules.
    services.udev.packages = [
      (pkgs.writeTextFile {
        name = "espressif-udev-rules";
        destination = "/lib/udev/rules.d/70-espressif.rules";
        text = ''
          SUBSYSTEM=="usb", ATTRS{idVendor}=="303a", TAG+="uaccess"
          SUBSYSTEM=="tty", ATTRS{idVendor}=="303a", TAG+="uaccess"
        '';
      })
    ];

    # Runs prebuilt binaries, like mise's Godot. If one fails, it names the
    # missing .so; add its package here.
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc.lib
        zlib
        vulkan-loader
        libGL
        wayland
        libxkbcommon
        libx11
        libxcursor
        libxext
        libxi
        libxinerama
        libxrandr
        libxrender
        alsa-lib
        libpulseaudio
        fontconfig
        freetype
        udev
        dbus
      ];
    };

    hardware.nvidia-container-toolkit.enable = config.my.nvidia.enable;
  };
}
