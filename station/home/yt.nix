# yt audio|video <link> [yt-dlp options]: download into the current directory.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  yt = pkgs.writeShellApplication {
    name = "yt";
    runtimeInputs = with pkgs; [
      yt-dlp
      ffmpeg
      deno # for YouTube's player challenges
    ];
    text = ''
      usage() {
        echo "usage: yt audio|video <link> [yt-dlp options...]" >&2
        exit 1
      }
      [ $# -ge 2 ] || usage
      mode=$1
      shift

      case "$mode" in
        audio)
          exec yt-dlp -x --audio-format mp3 --audio-quality 0 \
            --embed-thumbnail --embed-metadata \
            -o '%(title)s.%(ext)s' "$@"
          ;;
        video)
          exec yt-dlp -f 'bv*+ba/b' --merge-output-format mp4 \
            --embed-metadata --embed-subs \
            -o '%(title)s.%(ext)s' "$@"
          ;;
        *) usage ;;
      esac
    '';
  };
in
lib.mkIf osConfig.my.shell.enable {
  home.packages = [ yt ];
}
