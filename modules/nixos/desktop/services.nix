# Everyday services: sound, Bluetooth, removable drives, networking, sync and
# remote desktop.
{
  config,
  lib,
  pkgs,
  ...
}:
lib.mkIf config.my.desktop.enable {
  # Sound: PipeWire with ALSA and PulseAudio compatibility, managed by
  # WirePlumber. pavucontrol (modules/nixos/desktop/apps.nix) is the GUI.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;

    # Mic noise cancelling: a virtual "Noise Cancelling Mic" source that runs
    # the default mic through DeepFilterNet. Pick it as the input in apps (or
    # as the default in pavucontrol); the raw mic stays available as before.
    # The attenuation limit caps how much noise is removed. The plugin's
    # default (100 dB) removes everything and makes voices sound muffled and
    # robotic; raise it if noise still leaks through, lower it if it sounds off.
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
                  # Extra frames of internal buffering, so short PipeWire
                  # buffers don't make it click.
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

  # Bluetooth. WirePlumber adds paired headphones as audio devices on its own.
  # Pairing GUI: DMS in the niri session, blueman in the Hyprland session
  # (and blueman-manager from the launcher in both).
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    # Lets BlueZ report the battery level of headphones.
    settings.General.Experimental = true;
  };
  services.blueman.enable = true;

  # Removable drives. udisks2 does the mounting (udiskie, started by Home
  # Manager, mounts drives as soon as they are plugged in). gvfs adds trash,
  # phones (MTP) and network places to the file manager.
  services.udisks2.enable = true;
  services.gvfs.enable = true;

  # mDNS, so other machines on the LAN resolve as <hostname>.local
  # (e.g. http://xps.local:8384) and this one is reachable as station.local.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };

  # Tailscale VPN. Log in once with `sudo tailscale up`; the login is kept
  # across rebuilds. openFirewall opens its UDP port for direct connections.
  services.tailscale = {
    enable = true;
    openFirewall = true;
  };

  # Remote desktop: Sunshine streams this machine to Moonlight clients (over
  # the LAN or Tailscale). RustDesk cannot do this under niri, which has no
  # RemoteDesktop portal. Sunshine needs no portal: with CAP_SYS_ADMIN it
  # captures the screen through KMS, and it sends input through uinput.
  # Pair clients in the web UI at https://localhost:47990.
  services.sunshine = {
    enable = true;
    # Not started at login; start it with `systemctl --user start sunshine`.
    autoStart = false;
    capSysAdmin = true;
    # Sunshine only encodes with NVENC on Linux when it is built with CUDA.
    package = lib.mkIf config.my.nvidia.enable (pkgs.sunshine.override { cudaSupport = true; });
    # Only use KMS capture. Without this, Sunshine also tries the screen
    # sharing portal at startup, which pops up a "share screen" prompt on
    # every login.
    settings.capture = "kms";
  };

  # The CUDA libraries that build is linked against.
  my.unfreePackages = lib.mkIf config.my.nvidia.enable [
    "cuda_cudart"
    "cuda_nvcc"
    "libnvvm"
    "cuda_crt"
    "cccl"
  ];

  # The streaming ports, as services.sunshine.openFirewall would open them,
  # but without 47990, so the web UI (where pairing is approved) can only be
  # reached from this machine.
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

  # File sync between devices, running as the main user. Devices and folders
  # are added in the web UI at http://127.0.0.1:8384 and kept across rebuilds.
  services.syncthing =
    let
      home = config.users.users.${config.my.user.name}.home;
    in
    {
      enable = true;
      user = config.my.user.name;
      dataDir = home;
      configDir = "${home}/.config/syncthing";
      # 22000 TCP/UDP for sync, 21027 UDP for local discovery.
      openDefaultPorts = true;
      overrideDevices = false;
      overrideFolders = false;
    };
}
