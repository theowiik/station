# zsh, Starship, zoxide, fzf, eza, bat and aliases.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  # Listed by nix-help. Entries whose name and command differ become aliases.
  aliases = [
    {
      name = "nix-help";
      command = "nix-help";
      description = "this overview";
    }
  ]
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
    {
      name = "station";
      command = "station";
      description = "Station, spinning";
    }
  ]
  ++ [
    {
      name = "nix-rebuild";
      command = "sudo nixos-rebuild switch --flake ~/station";
      description = "apply config changes from ~/station";
    }
    {
      name = "nix-update";
      command = "nix-update";
      description = "update all flake inputs, or pass input names to update only those";
    }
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

  pill = color: text: "[](fg:${color})[${text}](bg:${color} fg:crust)[](fg:${color}) ";
in
lib.mkIf osConfig.my.shell.enable {
  home.packages = [ nixHelp ];

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion = {
      enable = true;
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

      if [[ -e ${osConfig.my.theme.fonts.mono.package}/locked ]]; then
        print -P "%F{yellow}Fonts are locked: run 'git-crypt unlock <key>' in ~/station, then nix-rebuild.%f"
      fi

      function nix-update {
        nix flake update --flake ~/station "$@" && sudo nixos-rebuild switch --flake ~/station
      }
    '';
  };

  # user@host only shows over SSH.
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
      right_format = "$time";

      # Root in red.
      username = {
        format = "[](fg:pink)[$user]($style)";
        style_user = "bg:pink fg:crust";
        style_root = "bold bg:red fg:crust";
      };
      hostname = {
        format = "[@$hostname](bg:pink fg:crust)[](fg:pink) ";
      };

      directory = {
        format = pill "lavender" " $path$read_only";
        truncation_length = 4;
        truncation_symbol = "…/";
        truncate_to_repo = false;
        read_only = " 󰌾";
      };

      git_branch = {
        format = pill "mauve" "$symbol$branch";
        symbol = " ";
      };
      git_state.format = "(${pill "yellow" "$state( $progress_current/$progress_total)"})";
      git_status.format = "(${pill "peach" "$all_status$ahead_behind"})";

      nix_shell = {
        format = pill "sapphire" "$symbol$state";
        symbol = "󱄅 ";
        impure_msg = "nix-shell";
        pure_msg = "pure";
      };

      python = {
        format = pill "yellow" "$symbol$version( \\($virtualenv\\))";
        symbol = " ";
      };
      nodejs = {
        format = pill "green" "$symbol$version";
        symbol = " ";
      };
      rust = {
        format = pill "peach" "$symbol$version";
        symbol = " ";
      };

      cmd_duration = {
        format = "[󰔟 $duration]($style)";
        style = "overlay1";
        min_time = 2000;
      };

      time = {
        disabled = false;
        format = "[󰥔 $time]($style)";
        time_format = "%H:%M";
        style = "overlay1";
      };

      character = {
        success_symbol = "[ ](bold green)";
        error_symbol = "[ ](bold red)";
      };
    };
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  # fd respects .gitignore.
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
        bg = "-1";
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

  programs.eza = {
    enable = true;
    enableZshIntegration = true;
    icons = "auto";
    git = true;
  };

  # "ansi" uses the terminal's colors.
  programs.bat = {
    enable = true;
    config.theme = "ansi";
  };
}
