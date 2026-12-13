# FL Studio under Wine with WineASIO. FL itself is installed by hand:
#   flstudio install ~/Downloads/flstudio_win64_*.exe
#   flstudio, sign in, then Options > Audio settings > Device: WineASIO
# Other Windows tools: `flstudio wine <program.exe>`.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.flstudio;

  # FL 26.1.4+ needs Wine 11.21+ (https://bugs.winehq.org/show_bug.cgi?id=60273).
  wine = pkgs.wineWow64Packages.unstable;

  wineasio = pkgs.wineasio.override {
    wineWow64Packages = pkgs.wineWow64Packages // {
      stable = wine;
    };
  };

  # The DLL calls itself wineasio.dll, but nixpkgs names it wineasio64.dll.
  wineasioDlls = pkgs.runCommand "wineasio-dlls" { } ''
    mkdir -p $out/x86_64-windows $out/x86_64-unix
    for name in wineasio wineasio64; do
      ln -s ${wineasio}/lib/wine/x86_64-windows/wineasio64.dll $out/x86_64-windows/$name.dll
      ln -s ${wineasio}/lib/wine/x86_64-unix/wineasio64.dll.so $out/x86_64-unix/$name.dll.so
    done
  '';

  flstudio = pkgs.writeShellApplication {
    name = "flstudio";
    runtimeInputs = [
      wine
      pkgs.libnotify
    ];
    text = ''
      export WINEPREFIX="''${XDG_DATA_HOME:-$HOME/.local/share}/wineprefixes/flstudio"
      export WINEDLLPATH="${wineasioDlls}"
      # PipeWire's JACK library, for this process only.
      export LD_LIBRARY_PATH="${config.services.pipewire.package.jack}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
      export WINEDEBUG="''${WINEDEBUG:--all}"

      # Registers WineASIO once. The overrides skip the Mono and Gecko prompts.
      setup_prefix() {
        if [ ! -e "$WINEPREFIX/.wineasio-registered" ]; then
          mkdir -p "$WINEPREFIX"
          WINEDLLOVERRIDES="mscoree,mshtml=" wine regsvr32 /s wineasio64.dll
          touch "$WINEPREFIX/.wineasio-registered"
        fi
      }

      case "''${1:-}" in
        install)
          if [ $# -ne 2 ] || [ ! -f "$2" ]; then
            echo "usage: flstudio install <path to the FL Studio installer .exe>" >&2
            exit 1
          fi
          setup_prefix
          exec wine "$2"
          ;;
        wine)
          shift
          setup_prefix
          exec wine "$@"
          ;;
      esac

      # The folder is named after the release, so take the newest.
      exe=$(find "$WINEPREFIX/drive_c/Program Files/Image-Line" -maxdepth 2 \
        -name FL64.exe 2>/dev/null | sort -V | tail -n 1 || true)

      if [ -z "$exe" ]; then
        msg="FL Studio is not installed yet. Download the installer from image-line.com and run: flstudio install <installer.exe>"
        echo "$msg" >&2
        notify-send --app-name="FL Studio" "FL Studio is not installed" "$msg" || true
        exit 1
      fi

      setup_prefix
      # About 5 ms, for FL only.
      export PIPEWIRE_LATENCY="''${PIPEWIRE_LATENCY:-256/48000}"
      exec wine "$exe" "$@"
    '';
  };

  desktopItem = pkgs.makeDesktopItem {
    name = "flstudio";
    desktopName = "FL Studio";
    genericName = "Digital audio workstation";
    exec = "flstudio";
    icon = "audio-x-generic";
    categories = [
      "AudioVideo"
      "Audio"
    ];
    startupWMClass = "fl64.exe";
  };
in
{
  options.my.flstudio.enable = lib.mkEnableOption "the FL Studio launcher with Wine and WineASIO (FL Studio itself is installed by hand)";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      flstudio
      desktopItem
    ];
  };
}
