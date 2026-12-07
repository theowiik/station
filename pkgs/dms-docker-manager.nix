# Docker Manager (https://github.com/LuckShiba/DmsDockerManager), a
# DankMaterialShell bar widget for Docker containers.
#
# Built from my fork at a commit with a fix for Docker 29, which upstream
# does not have yet (LuckShiba/DmsDockerManager#14). Once that is merged,
# switch owner to LuckShiba and rev to a release.
#
# To update: change rev, then put the new hash in hash (build once and copy
# it from the error).
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:
stdenvNoCC.mkDerivation {
  pname = "dms-docker-manager";
  version = "1.4.0-unstable-2026-12-07";

  src = fetchFromGitHub {
    owner = "theowiik";
    repo = "DmsDockerManager";
    rev = "443f8c910a542c73fb23b5636f167a8d94b5f972";
    hash = "sha256-rpMVku/e/sDzky1CZgISiYUiqAHiro5JND1x2J/x9xk=";
  };

  # The plugin is the QML files and plugin.json, used as they are.
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    cp plugin.json qmldir *.qml LICENSE $out/
    runHook postInstall
  '';

  meta = {
    description = "Docker container widget for DankMaterialShell";
    homepage = "https://github.com/LuckShiba/DmsDockerManager";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
