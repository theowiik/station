{
  description = "NixOS configuration for my gaming desktop";

  inputs = {
    # NixOS 26.11 "Zokor", the current stable release.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Claude Code, Codex and T3 Code release far faster than the stable channel
    # backports them, so those packages come from unstable instead. So does
    # Wine, for a fix FL Studio needs (see modules/nixos/flstudio.nix). And Deno
    # and yt-dlp: yt-dlp needs a recent version to keep up with YouTube, and
    # stable sometimes ships a Deno the binary cache has not built yet, which
    # then compiles V8 from source and fails. Unstable has both cached. And
    # DankMaterialShell (dms-shell), whose 2.x plugins need more than the
    # stable 1.4.6 has.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # The Home Manager branch that matches NixOS 26.11.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # maccel, a mouse acceleration kernel module with curves for games (like
    # Raw Accel on Windows). Not in nixpkgs; its own flake has the NixOS module.
    #
    # Pinned to the commit of Gnarus-G/maccel#129, which fixes the kernel
    # module build on NixOS 26.11 (Gnarus-G/maccel#128). Once that is merged,
    # go back to github:Gnarus-G/maccel.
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

      # Packages taken from unstable instead of the pinned stable release.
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

      # This pkgs set is built outside the NixOS module system, so the
      # my.unfreePackages allowlist in modules/nixos/base.nix cannot reach it.
      # The same list above therefore doubles as the unfree allowlist here.
      unstablePkgs = import nixpkgs-unstable {
        inherit system;
        config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) unstablePackages;
      };

      unstableOverlay = _final: _prev: nixpkgs.lib.genAttrs unstablePackages (name: unstablePkgs.${name});

      # A host is the shared modules plus its own directory under hosts/.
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

      # `nix fmt` formats every Nix file in the repo.
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;
    };
}
