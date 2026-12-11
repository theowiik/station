# Docker Manager, a DMS bar widget for Docker containers.
# From my fork with a Docker 29 fix (LuckShiba/DmsDockerManager#14);
# switch back to upstream once it's merged.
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
