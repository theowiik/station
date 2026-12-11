# Sound, Bluetooth, drives, networking, sync and remote desktop.
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.my.desktop.enable {
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;

    # A "Noise Cancelling Mic" source through DeepFilterNet. The default 100 dB
    # limit makes voices sound robotic.
    extraConfig.pipewire."99-noise-cancelling" = {
      "context.modules" = [
        {
          name = "libpipewire-module-filter-chain";
          args = {
            "node.description" = "Noise Cancelling Mic";
            "media.name" = "Noise Cancelling Mic";
            "filter.graph".nodes = [
              {
                type = "ladspa";
                name = "deepfilter";
                plugin = "${pkgs.deepfilternet}/lib/ladspa/libdeep_filter_ladspa.so";
                label = "deep_filter_mono";
                control = {
                  "Attenuation Limit (dB)" = 30.0;
                  # Avoids clicks with short buffers.
                  "Min Processing Buffer (frames)" = 2.0;
                };
              }
            ];
            "audio.rate" = 48000;
            "audio.position" = [ "MONO" ];
            "capture.props" = {
              "node.name" = "capture.deepfilter_source";
              "node.latency" = "1024/48000";
              "node.passive" = true;
            };
            "playback.props" = {
              "node.name" = "deepfilter_source";
              "node.latency" = "1024/48000";
              "media.class" = "Audio/Source";
            };
          };
        }
      ];
    };
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    # Headphone battery level.
    settings.General.Experimental = true;
  };
  services.blueman.enable = true;

  services.udisks2.enable = true;
  services.gvfs.enable = true;

  # <hostname>.local on the LAN.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # Log in once with `sudo tailscale up`.
  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  # Streams to Moonlight. Captures through KMS, so no portal is needed (niri has
  # no RemoteDesktop portal). Pair at https://localhost:47990.
  services.sunshine = {
    enable = true;
    # Start with `systemctl --user start sunshine`.
    autoStart = false;
    capSysAdmin = true;
    # NVENC needs CUDA.
    package = lib.mkIf config.my.nvidia.enable (pkgs.sunshine.override { cudaSupport = true; });
    # Otherwise it asks to share the screen on every login.
    settings.capture = "kms";
  };

  my.unfreePackages = lib.mkIf config.my.nvidia.enable [
    "cuda_cudart"
    "cuda_nvcc"
    "libnvvm"
    "cuda_crt"
    "cccl"
  ];

  # services.sunshine.openFirewall minus 47990, so the web UI stays local.
  networking.firewall = {
    allowedTCPPorts = [
      47984
      47989
      48010
    ];
    allowedUDPPorts = [
      47998
      47999
      48000
      48002
      48010
    ];
  };

  # Set up in the web UI at http://127.0.0.1:8384.
  services.syncthing =
    let
      home = config.users.users.${config.my.user.name}.home;
    in
    {
      enable = true;
      user = config.my.user.name;
      dataDir = home;
      configDir = "${home}/.config/syncthing";
      openDefaultPorts = true;
      overrideDevices = false;
      overrideFolders = false;
    };
}
