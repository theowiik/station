# The station commands, for every machine this repo sets up:
# station-help, station-rebuild and station-update.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.station;

  width = lib.foldl' lib.max 0 (map (a: lib.stringLength a.name) cfg.commands);

  stationHelp = pkgs.writeShellScriptBin "station-help" ''
    if [ -t 1 ]; then b=$'\e[1m'; d=$'\e[2m'; r=$'\e[0m'; else b= d= r=; fi
    if command -v nixos-version >/dev/null; then os="NixOS $(nixos-version)"; else os=$(uname -sr); fi

    printf '%s%s%s  %s\n\n' "$b" "$(uname -n)" "$r" "$os"

    printf '%sCommands%s\n' "$b" "$r"
    ${lib.concatMapStrings (a: ''
      printf '  %-${toString width}s  %s\n' ${lib.escapeShellArg a.name} ${lib.escapeShellArg a.description}
    '') cfg.commands}
    printf '\n%sConfig%s\n' "$b" "$r"
    printf '  ~/station            edit here, then run station-rebuild\n'
    printf '  ~/station/README.md  install notes and layout of the repo\n'
  '';

  stationRebuild = pkgs.writeShellScriptBin "station-rebuild" ''
    exec ${cfg.switchCommand} "$@"
  '';

  stationUpdate = pkgs.writeShellScriptBin "station-update" ''
    nix flake update --flake ~/station "$@" && exec ${lib.getExe stationRebuild}
  '';
in
{
  options.my.station = {
    switchCommand = lib.mkOption {
      type = lib.types.str;
      example = "home-manager switch --flake ~/station#mac";
      description = "Applies the config in ~/station. Run by station-rebuild and station-update.";
    };

    commands = lib.mkOption {
      type = lib.types.listOf (lib.types.attrsOf lib.types.str);
      default = [ ];
      description = "Commands listed by station-help, each with a name and description.";
    };
  };

  config = {
    home.packages = [
      stationHelp
      stationRebuild
      stationUpdate
    ];

    # First in station-help, before the ones other modules add.
    my.station.commands = lib.mkBefore (
      [
        {
          name = "station-help";
          description = "this overview";
        }
        {
          name = "station-rebuild";
          description = "apply config changes from ~/station";
        }
        {
          name = "station-update";
          description = "update all flake inputs, then rebuild; pass input names to update only those";
        }
      ]
      ++ lib.optional config.lazyterm.shell.enable {
        name = "lazyterm-help";
        description = "everything the terminal setup does, with examples";
      }
      ++ lib.optional config.lazyterm.terminal.enable {
        name = "kitty-help";
        description = "kitty keys for tabs, splits and scrollback";
      }
    );
  };
}
