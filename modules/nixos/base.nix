# Nix, boot loader, networking and power for every host.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.my = {
    unfreePackages = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = ''
        Unfree packages that may be installed, by package name. Each module
        adds the ones it needs, so the full list stays explicit.
      '';
    };

    hardwarePlaceholder = lib.mkOption {
      type = lib.types.bool;
      default = false;
      internal = true;
      description = "Set by the placeholder hardware-configuration.nix files.";
    };
  };

  config = {
    warnings = lib.optional config.my.hardwarePlaceholder ''
      hosts/${config.networking.hostName}/hardware-configuration.nix is still the
      placeholder. Replace it with the output of nixos-generate-config before
      installing (see README.md).
    '';

    nixpkgs.config.allowUnfreePredicate = pkg: builtins.elem (lib.getName pkg) config.my.unfreePackages;

    nix = {
      settings.experimental-features = [
        "nix-command"
        "flakes"
      ];

      channel.enable = false;

      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
        persistent = true;
      };

      optimise = {
        automatic = true;
        dates = [ "weekly" ];
      };
    };

    boot.loader = {
      systemd-boot = {
        enable = true;
        # Also keeps the EFI partition from filling up with old kernels.
        configurationLimit = 10;
        editor = false;
      };
      efi.canTouchEfiVariables = true;
    };

    systemd.sleep.settings.Sleep = {
      AllowHibernation = "no";
      AllowHybridSleep = "no";
      AllowSuspendThenHibernate = "no";
    };

    networking.networkmanager.enable = true;
    networking.firewall.enable = true;

    zramSwap.enable = true;
    services.fstrim.enable = true;

    environment.systemPackages = with pkgs; [
      git
      curl
      wget
      pciutils
      usbutils
    ];
  };
}
