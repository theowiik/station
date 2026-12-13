# The main user, with Home Manager.
{ config, lib, ... }:
let
  cfg = config.my.user;
in
{
  options.my.user = {
    name = lib.mkOption {
      type = lib.types.str;
      description = "Login name of the main user.";
    };

    fullName = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "Full name of the main user.";
    };
  };

  config = {
    users.users.${cfg.name} = {
      isNormalUser = true;
      description = cfg.fullName;
      extraGroups = [
        "wheel"
        "networkmanager"
      ];
      # No password in the repo. Set it with `passwd`.
    };

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      # Move files Home Manager wants to manage aside instead of failing.
      backupFileExtension = "hm-backup";
      overwriteBackup = true;

      users.${cfg.name} = {
        imports = [ ../home ];
        home.stateVersion = "26.05";
      };
    };
  };
}
