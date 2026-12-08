# The graphical desktop.
#
# Niri with DankMaterialShell (Dux Shell).
{ lib, ... }:
let
  inherit (lib) mkOption types;
in
{
  imports = [
    ./sessions.nix
    ./services.nix
    ./fonts.nix
    ./apps.nix
  ];

  options.my.desktop = {
    enable = lib.mkEnableOption "the graphical desktop (niri)";

    niri.renderDevice = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/dev/dri/renderD129";
      description = ''
        DRM render node that niri renders on. null lets niri pick the primary
        GPU. Only needed if niri picks the wrong GPU on a machine with more
        than one.
      '';
    };

    niri.outputs = mkOption {
      type = types.lines;
      default = "";
      example = ''
        output "DP-1" {
            mode "2560x1440@164.958"
            position x=0 y=0
        }
      '';
      description = ''
        niri output blocks (KDL): mode, position and on/off of each monitor.
        Empty means niri detects the monitors and places them left to right
        by itself. Names come from `niri msg outputs`.
      '';
    };

  };
}
