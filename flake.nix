{
  description = "NixOS configuration for my gaming desktop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Fast-moving or broken-on-stable packages (see unstablePackages).
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Mouse acceleration. Pinned to Gnarus-G/maccel#129, which fixes the build
    # (Gnarus-G/maccel#128). Go back to upstream once it's merged.
    maccel = {
      url = "github:chrisheib/maccel/0d16625d24f3b8c3d1d82d839599f5bd3be1852c";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      maccel,
      ...
    }:
    let
      system = "x86_64-linux";

      unstablePackages = [
        "claude-code"
        "codex"
        "t3code"
        "wineWow64Packages"
        "deno"
        "yt-dlp"
        "fluxer-bin"
        "dms-shell"
      ];

      # Built outside the module system, so my.unfreePackages can't reach it.
      unstablePkgs = import nixpkgs-unstable {
        inherit system;
        config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) unstablePackages;
      };

      unstableOverlay = _final: _prev: nixpkgs.lib.genAttrs unstablePackages (name: unstablePkgs.${name});

      mkHost =
        hostDir:
        nixpkgs.lib.nixosSystem {
          modules = [
            home-manager.nixosModules.home-manager
            maccel.nixosModules.default
            ./modules/nixos
            hostDir
            { nixpkgs.overlays = [ unstableOverlay ]; }
          ];
        };
    in
    {
      nixosConfigurations = {
        station = mkHost ./hosts/station;
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;
    };
}
