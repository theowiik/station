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

    # Codex 0.177.3 (needed for gpt-6.3-astra), pinned to NixOS/nixpkgs#601122.
    # Remove once nixos-unstable has it, put "codex" back in unstablePackages,
    # and drop the t3code override.
    nixpkgs-codex.url = "github:NikoPit/nixpkgs/98d66418fbcbc7f98bc121fc9f69bb64c1c7ff16";

    # PPPSLLC Mozart and PPPSLLC Kubrick, built from source (station/home/pppsllc.nix).
    pppsllc = {
      url = "github:theowiik/pppsllc-toolbox?dir=desktop";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      maccel,
      nixpkgs-codex,
      pppsllc,
      ...
    }:
    let
      system = "x86_64-linux";

      unstablePackages = [
        "claude-code"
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

      unstableOverlay =
        _final: _prev:
        nixpkgs.lib.genAttrs unstablePackages (name: unstablePkgs.${name})
        // {
          codex = nixpkgs-codex.legacyPackages.${system}.codex;
          # t3code wraps its own codex onto PATH, so give it the pinned one too.
          t3code = unstablePkgs.t3code.override { codex = nixpkgs-codex.legacyPackages.${system}.codex; };
          inherit (pppsllc.packages.${system}) pppsllc-mozart pppsllc-kubrick;
          # The apps' icons, for their launcher entries in station/home/pppsllc.nix.
          pppsllc-icons = "${pppsllc}/packaging/icons";
        };

      mkHost =
        hostDir:
        nixpkgs.lib.nixosSystem {
          modules = [
            home-manager.nixosModules.home-manager
            maccel.nixosModules.default
            ./station/nixos
            hostDir
            { nixpkgs.overlays = [ unstableOverlay ]; }
          ];
        };
      # The other machines: lazyterm and the station commands, with standalone Home Manager.
      mkHome =
        hostSystem: file:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${hostSystem};
          modules = [
            ./lazyterm
            file
          ];
        };
    in
    {
      nixosConfigurations = {
        station = mkHost ./station;
      };

      homeModules.lazyterm = ./lazyterm;

      homeConfigurations = {
        mac = mkHome "aarch64-darwin" ./hosts/mac.nix;
        linux = mkHome "x86_64-linux" ./hosts/linux.nix;
      };

      # The docs site (docs/), built with Zensical.
      # `nix run .#docs-serve` previews it with live reload.
      packages.${system} =
        let
          pkgs = nixpkgs.legacyPackages.${system};
          zensical = lib.getExe pkgs.zensical;
          lib = nixpkgs.lib;
        in
        {
          docs = pkgs.runCommand "station-docs" { } ''
            cp -r ${./docs} docs && chmod -R u+w docs && cd docs
            ${zensical} build --strict
            mv site $out
          '';
          docs-serve = pkgs.writeShellScriptBin "docs-serve" ''
            exec ${zensical} serve --config-file "$(git rev-parse --show-toplevel)/docs/mkdocs.yml" "$@"
          '';
        };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;
    };
}
