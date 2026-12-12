# Each module follows the matching NixOS switch (osConfig.my.*).
{
  imports = [
    ./theme.nix
    ./desktop.nix
    ./terminal.nix
    ./niri.nix
    ./dms.nix
    ./shell.nix
    ./yt.nix
    ./devtools.nix
    ./zed.nix
    ./pppsllc.nix
  ];
}
