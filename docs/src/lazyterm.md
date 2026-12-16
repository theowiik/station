# lazyterm

```
| _._  _|_ _ ._._ _
|(_|/_\/|_(/_| | | |
      /
```

A terminal setup as a Home Manager module.
Works on NixOS, macOS and other Linux.
`lazyterm-help` lists every feature with examples.

## What's included

| Tool | What it does |
|---|---|
| zsh | suggestions from history, syntax highlighting, shared 50k history |
| Starship | prompt with folder, git, nix shell and language versions |
| eza | `ls` with icons and git status |
| zoxide | jump to folders you use |
| fzf | fuzzy search for history, files and folders |
| bat | `cat` with syntax highlighting |
| fd | fast `find` |
| gdu | see what takes up disk space |
| kitty | terminal with tabs in a sidebar and splits |
| fastfetch | greeting with the lazyterm logo |

## Examples

```sh
ll                 # long listing with git status
la                 # same, with hidden files
lt                 # tree, two levels deep
z proj             # jump to the most used folder matching "proj"
zi                 # pick a recent folder
bat file.py        # show a file with highlighting
fd -e nix          # find .nix files
```

| Key | |
|---|---|
| Ctrl+R | search history |
| Ctrl+T | pick files |
| Alt+C | pick a folder and cd |
| `**<Tab>` | fuzzy pick for any command |
| Right arrow | accept suggestion |

`kitty-help` lists the kitty shortcuts.

## Options

| Option | |
|---|---|
| `lazyterm.shell.enable` | zsh, Starship and the tools |
| `lazyterm.terminal.enable` | kitty and fastfetch |

Colors and fonts come from [`my.theme`](theme.md).

## Set up on another machine

1. Install Nix with flakes, for example with the [Determinate installer](https://determinate.systems/nix-installer/).
2. Create `~/.config/home-manager/flake.nix`:

    ```nix
    {
      inputs = {
        nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
        home-manager.url = "github:nix-community/home-manager";
        home-manager.inputs.nixpkgs.follows = "nixpkgs";
        station.url = "github:theowiik/station";
      };

      outputs = { nixpkgs, home-manager, station, ... }: {
        homeConfigurations.me = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.aarch64-darwin; # or x86_64-linux
          modules = [
            station.homeModules.lazyterm
            {
              home.username = "me";
              home.homeDirectory = "/Users/me"; # or /home/me
              home.stateVersion = "26.11";
              lazyterm.shell.enable = true;
              lazyterm.terminal.enable = true;
            }
          ];
        };
      };
    }
    ```

3. Apply it:

    ```sh
    nix run home-manager -- switch --flake ~/.config/home-manager#me
    ```

On Linux without NixOS, see the [Linux notes](other-computers.md#linux).
