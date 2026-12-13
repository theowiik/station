# Helium browser, wrapping the official AppImage.
{
  lib,
  appimageTools,
  fetchurl,
}:
let
  pname = "helium";
  version = "0.23.1.1";

  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64.AppImage";
    hash = "sha256-wnixBfFwhBQCVGAizUwTXXyxfsbfLhK9olcHcfwMsLY=";
  };

  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  # niri spawns from a short-lived thread, and --die-with-parent killed the
  # browser as soon as it exited.
  dieWithParent = false;

  extraInstallCommands = ''
    install -Dm444 ${contents}/helium.desktop -t $out/share/applications
    install -Dm444 ${contents}/usr/share/icons/hicolor/256x256/apps/helium.png \
      -t $out/share/icons/hicolor/256x256/apps
  '';

  meta = {
    description = "Chromium-based web browser";
    homepage = "https://helium.computer";
    license = lib.licenses.gpl3Only;
    mainProgram = "helium";
    platforms = [ "x86_64-linux" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
