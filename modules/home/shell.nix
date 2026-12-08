# Plain zsh: completion, history, autosuggestions and syntax highlighting
# (all built into Home Manager), a Starship prompt, zoxide, fzf, eza, bat and a
# few aliases. No framework and no personal repos.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  # The commands, in the order nix-help lists them. Entries whose name and
  # command differ also become zsh aliases.
  aliases = [
    {
      name = "nix-help";
      command = "nix-help";
      description = "this overview";
    }
  ]
  # niri-help and kitty-help come from modules/home/niri.nix and
  # modules/home/terminal.nix, which only exist with a desktop.
  ++ lib.optionals osConfig.my.desktop.enable [
    {
      name = "niri-help";
      command = "niri-help";
      description = "niri keybinds; niri-help <word> filters them";
    }
    {
      name = "kitty-help";
      command = "kitty-help";
      description = "kitty keys for tabs, splits and scrollback";
    }
  ]
  ++ [
    {
      name = "nix-rebuild";
      # The flake output is picked by hostname.
      command = "sudo nixos-rebuild switch --flake ~/station";
      description = "apply config changes from ~/station";
    }
    {
      name = "nix-update";
      command = "nix-update";
      description = "update all flake inputs, or pass input names to update only those";
    }
    # eza (below) also makes `ls` itself eza, with icons and git status.
    {
      name = "ll";
      command = "eza -l";
      description = "long listing with git status";
    }
    {
      name = "la";
      command = "eza -la";
      description = "like ll, plus hidden files";
    }
    {
      name = "lt";
      command = "eza --tree --level=2";
      description = "directory tree, two levels deep";
    }
  ];

  shellAliases = lib.listToAttrs (
    map (a: lib.nameValuePair a.name a.command) (lib.filter (a: a.name != a.command) aliases)
  );

  width = lib.foldl' lib.max 0 (map (a: lib.stringLength a.name) aliases);

  nixHelp = pkgs.writeShellScriptBin "nix-help" ''
    if [ -t 1 ]; then b=$'\e[1m'; d=$'\e[2m'; r=$'\e[0m'; else b= d= r=; fi

    printf '%s%s%s  NixOS %s\n\n' "$b" "$(${pkgs.hostname}/bin/hostname)" "$r" "$(nixos-version)"

    printf '%sCommands%s\n' "$b" "$r"
    ${lib.concatMapStrings (a: ''
      printf '  %-${toString width}s  %s\n' ${lib.escapeShellArg a.name} ${lib.escapeShellArg a.description}
      ${lib.optionalString (a.name != a.command) ''
        printf '  %-${toString width}s  %s%s%s\n' "" "$d" ${lib.escapeShellArg a.command} "$r"
      ''}
    '') aliases}
    printf '\n%sConfig%s\n' "$b" "$r"
    printf '  ~/station            edit here, then run nix-rebuild\n'
    printf '  ~/station/README.md  install notes and layout of the repo\n'
  '';
in
lib.mkIf osConfig.my.shell.enable {
  home.packages = [ nixHelp ];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion = {
      enable = true;
      # Grey suggestions from history first, then from Tab completion, so file
      # and command names show up even when they are not in the history yet.
      strategy = [
        "history"
        "completion"
      ];
    };
    syntaxHighlighting.enable = true;

    history = {
      size = 50000;
      save = 50000;
      ignoreAllDups = true;
      share = true;
    };

    inherit shellAliases;

    initContent = ''
      bindkey -e

      function nix-update {
        nix flake update --flake ~/station "$@" && sudo nixos-rebuild switch --flake ~/station
      }
    '';
  };

  # The prompt, two lines:
  #
  #   ~/station   main !1 ?2   nix-shell  took 3s
  #      (the NixOS logo)
  #
  # user@host only shows over SSH. The logo on the second line turns red when
  # the last command failed. Colors are the shared palette (modules/nixos/theme.nix).
  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = true;
      palette = "station";
      palettes.station = osConfig.my.theme.palette;

      format = lib.concatStrings [
        "$username"
        "$hostname"
        "$directory"
        "$git_branch"
        "$git_state"
        "$git_status"
        "$nix_shell"
        "$python"
        "$nodejs"
        "$rust"
        "$cmd_duration"
        "$line_break"
        "$character"
      ];

      username = {
        format = "[$user]($style)";
        style_user = "bold mauve";
        style_root = "bold red";
      };
      hostname = {
        format = "[@$hostname]($style) ";
        style = "bold mauve";
      };

      directory = {
        format = "[$path]($style)[$read_only]($read_only_style) ";
        style = "bold lavender";
        truncation_length = 4;
        truncation_symbol = "…/";
        truncate_to_repo = false;
        read_only = " 󰌾";
        read_only_style = "red";
      };

      git_branch = {
        format = "[$symbol$branch]($style) ";
        symbol = " ";
        style = "bold mauve";
      };
      git_state.style = "bold yellow";
      git_status = {
        format = "([$all_status$ahead_behind]($style) )";
        style = "peach";
      };

      nix_shell = {
        format = "[$symbol$state]($style) ";
        symbol = " ";
        style = "bold sapphire";
        impure_msg = "nix-shell";
        pure_msg = "pure";
      };

      python = {
        format = "[$symbol$version( \\($virtualenv\\))]($style) ";
        symbol = " ";
        style = "yellow";
      };
      nodejs = {
        format = "[$symbol$version]($style) ";
        symbol = " ";
        style = "green";
      };
      rust = {
        format = "[$symbol$version]($style) ";
        symbol = " ";
        style = "peach";
      };

      cmd_duration = {
        format = "[took $duration]($style)";
        style = "overlay1";
        min_time = 2000;
      };

      character = {
        success_symbol = "[ ](bold green)"; # the space keeps the logo apart from what you type
        error_symbol = "[ ](bold red)";
      };
    };
  };

  # `z proj` jumps to the most used directory matching "proj"; `zi` picks one
  # with fzf.
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  # Fuzzy finder. Ctrl+R searches history, Ctrl+T inserts a file path, Alt+C
  # cds into a subdirectory. fd lists the files, so .gitignore is respected.
  programs.fzf =
    let
      c = osConfig.my.theme.palette;
    in
    {
      enable = true;
      enableZshIntegration = true;
      defaultCommand = "fd --type f --hidden --exclude .git";
      fileWidget.command = "fd --type f --hidden --exclude .git";
      changeDirWidget.command = "fd --type d --hidden --exclude .git";
      colors = {
        fg = c.text;
        bg = "-1"; # the terminal background
        hl = c.${osConfig.my.theme.accent};
        "fg+" = c.text;
        "bg+" = c.surface1;
        "hl+" = c.${osConfig.my.theme.accent};
        info = c.overlay2;
        prompt = c.mauve;
        pointer = c.mauve;
        marker = c.green;
        spinner = c.mauve;
        header = c.subtext0;
        border = c.surface2;
      };
    };

  # ls replacement: `ls` is eza with icons (from the Nerd Font) and git status.
  programs.eza = {
    enable = true;
    enableZshIntegration = true;
    icons = "auto";
    git = true;
  };

  # cat with syntax highlighting and git changes in the margin. The "ansi"
  # theme uses the terminal's own colors, so it follows the Graphite palette.
  programs.bat = {
    enable = true;
    config.theme = "ansi";
  };
}
