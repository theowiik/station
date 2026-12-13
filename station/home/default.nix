# Each module follows the matching NixOS switch (osConfig.my.*).
{
  imports = [
    ../../lazyterm
    ./nixos.nix
    ./theme.nix
    ./desktop.nix
    ./niri.nix
    ./dms.nix
    ./yt.nix
    ./devtools.nix
    ./zed.nix
    ./pppsllc.nix
  ];
}
