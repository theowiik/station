# PPPSLLC Mozart and PPPSLLC Kubrick (the pppsllc flake input, via the overlay in flake.nix).
# The packages ship no .desktop files, so the launcher entries are made here.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  entry = slug: name: comment: categories: {
    inherit name comment categories;
    exec = "${pkgs.${slug}}/bin/${slug}";
    icon = "${pkgs.pppsllc-icons}/${slug}.png";
    terminal = false;
  };
in
lib.mkIf osConfig.my.desktop.enable {
  home.packages = with pkgs; [
    pppsllc-mozart
    pppsllc-kubrick
  ];

  xdg.desktopEntries = {
    pppsllc-mozart = entry "pppsllc-mozart" "PPPSLLC Mozart" "Make music" [
      "AudioVideo"
      "Audio"
    ];
    pppsllc-kubrick = entry "pppsllc-kubrick" "PPPSLLC Kubrick" "Edit video" [
      "AudioVideo"
      "Video"
    ];
  };
}
