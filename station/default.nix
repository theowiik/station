# Ryzen 7 9800X3D, RTX 3070 (GA104), MSI B650 Tomahawk, MT7922 Wi-Fi, 32 GB.
{ pkgs, ... }:
let
  locale = {
    timeZone = "Europe/Stockholm";
    language = "en_US.UTF-8";
    formats = "sv_SE.UTF-8";
    keyboardLayout = "se";
  };

  # CUDA nixpkgs for Blender only.
  cudaPkgs = import pkgs.path {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = {
      allowUnfree = true;
      cudaSupport = true;
    };
  };
in
{
  imports = [
    ./hardware-configuration.nix
    ./nas.nix
    ./nas-backup.nix
    ./vm.nix
  ];

  networking.hostName = "station";
  my.locale = locale;

  my.user.name = "theo";

  my.desktop.enable = true;
  my.nvidia.enable = true;
  my.gaming.enable = true;
  my.flstudio.enable = true;
  my.windowsVm.enable = true;
  my.shell.enable = true;
  my.devtools.enable = true;

  # Free Resolve can't decode H.264/H.265 or AAC; convert first:
  # ffmpeg -i in.mp4 -c:v dnxhd -profile:v dnxhr_hq -c:a pcm_s16le out.mov
  # Blender with CUDA comes from the cache below; without it, it builds for
  # over an hour.
  environment.systemPackages = [
    pkgs.davinci-resolve
    cudaPkgs.blender
  ];
  my.unfreePackages = [ "davinci-resolve" ];

  nix.settings = {
    extra-substituters = [ "https://cache.nixos-cuda.org" ];
    extra-trusted-public-keys = [
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  hardware.cpu.amd.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  my.nvidia.powerManagement = false;

  # The Samsung is a TV, not a desk monitor.
  my.desktop.niri.outputs = ''
    output "PNP(BNQ) BenQ XL2411Z K5E04337SL0" {
        mode "1920x1080@60.000"
        position x=0 y=360
    }

    output "LG Electronics LG ULTRAGEAR 108MALF2AW84" {
        mode "2560x1440@164.958"
        position x=1920 y=0
        focus-at-startup
    }

    output "Samsung Electric Company SAMSUNG 0x01000E00" {
        off
    }
  '';

  my.gaming.steamDisableGpuCompositing = false;

  system.stateVersion = "26.05";
}
