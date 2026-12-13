# lazyterm: zsh, Starship, kitty and friends, set up the same on every machine.
# A Home Manager module that works with or without NixOS. Turn it on with
# lazyterm.shell.enable and lazyterm.terminal.enable; colors and fonts come from
# my.theme. Run lazyterm-help to see everything it does.
{
  imports = [
    ../shared/theme.nix
    ./shell.nix
    ./terminal.nix
  ];
}
