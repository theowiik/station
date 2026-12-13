# The greetd login screen, with the smiley spinning. Update crates with `cargo update`.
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
