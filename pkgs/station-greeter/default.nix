# station-greeter: my minimal greetd login screen, with the smiley from the
# DMS bar spinning above the password prompt. See src/main.rs.
#
# To update the crates: `cargo update` in this folder (for example in
# `nix shell nixpkgs#cargo`), then rebuild.
{
  lib,
  rustPlatform,
}:
rustPlatform.buildRustPackage {
  pname = "station-greeter";
  version = "0.1.0";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./Cargo.toml
      ./Cargo.lock
      ./src
    ];
  };

  cargoLock.lockFile = ./Cargo.lock;

  meta.mainProgram = "station-greeter";
}
