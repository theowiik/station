# zsh, Starship, zoxide, fzf, eza, bat and aliases, and lazyterm-help.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lazyterm;
  theme = config.my.theme;

  aliases = {
    ls = "eza";
    ll = "eza -l";
    la = "eza -la";
    lt = "eza --tree --level=2";
  };

  # Every feature, with examples. Colors only when printing to a terminal.
  lazytermHelp = pkgs.writeShellScriptBin "lazyterm-help" (
    ''
      if [ -t 1 ]; then b=$'\e[1m'; d=$'\e[2m'; a=$'\e[36m'; r=$'\e[0m'; else b= d= a= r=; fi
      h() { printf '\n%s%s%s\n' "$b" "$1" "$r"; }
      e() { printf '  %s%-26s%s %s\n' "$a" "$1" "$r" "$2"; }
      n() { printf '  %s%s%s\n' "$d" "$1" "$r"; }

      printf '%slazyterm%s  zsh, Starship and friends, set up the same on every machine\n' "$b" "$r"

      h "Files"
      e "ls" "list files, with icons"
      e "ll" "long listing, with git status"
      e "la" "like ll, plus hidden files"
      e "lt" "tree, two levels deep"
      e "lt src --level=4" "deeper tree of one folder"
      e "bat README.md" "show a file with syntax highlighting"
      e "bat -A script.sh" "show tabs, spaces and line endings too"
      e "fd report" "find files with report in the name"
      e "fd -e nix" "find .nix files"
      e "fd -H .env" "include hidden files"
      e "gdu" "see what takes up disk space, interactively"
      e "gdu ~/Downloads" "same, for one folder"

      h "Jumping around"
      e "z proj" "jump to the folder you use most that matches proj"
      e "z proj api" "match several words, in order"
      e "zi" "pick from the folders you've been to, with fzf"
      e "z -" "back to the previous folder"

      h "Fuzzy finding (fzf)"
      e "Ctrl+R" "search the command history"
      e "Ctrl+T" "pick files and paste their paths"
      e "Alt+C" "pick a folder and cd into it"
      e "bat **<Tab>" "pick a file for any command"
      e "cd **<Tab>" "pick a folder"
      e "kill **<Tab>" "pick a process"
      n "In the picker: type to filter, Tab to mark several, Enter to accept."

      h "Typing commands (zsh)"
      e "Right arrow / End" "accept the grey suggestion from your history"
      e "Alt+F" "accept one word of it"
      e "Up / Down" "step through history"
      e "Ctrl+A / Ctrl+E" "start / end of the line"
      e "Ctrl+W / Ctrl+U" "delete a word / the whole line"
      n "Commands turn green when they exist and red when they don't."
      n "History keeps 50,000 commands, without duplicates, shared between open shells."

      h "The prompt (Starship)"
      n "Shows, when they apply: user@host (over SSH), the folder, the git branch,"
      n "git state and changes, a nix shell, Python, Node and Rust versions,"
      n "and how long the last command took if over 2 seconds. The time is on the right."
      n "The arrow is green after a command worked and red after it failed."
    ''
    + lib.optionalString cfg.terminal.enable ''

      h "The terminal (kitty)"
      e "kitty-help" "every kitty shortcut: tabs, splits, scrollback"
      e "Ctrl+Shift+Enter" "split the window"
      e "Ctrl+Shift+T" "new tab"
      e "Ctrl+Shift+G" "last command's output in a pager"
      e "Ctrl+Shift+E" "open a link on screen"
      e "fastfetch" "the greeting, again"
    ''
  );

  pill = color: text: "[](fg:${color})[${text}](bg:${color} fg:crust)[](fg:${color}) ";
in
{
  options.lazyterm.shell.enable = lib.mkEnableOption "zsh, Starship and the command line tools around them";

  config = lib.mkIf cfg.shell.enable {
    # fd is used by fzf below.
    home.packages = [
      lazytermHelp
      pkgs.fd
      pkgs.gdu
    ];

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

      shellAliases = aliases;

      initContent = ''
        bindkey -e
      '';
    };

    # user@host only shows over SSH.
    programs.starship = {
      enable = true;
      enableZshIntegration = true;
      settings = {
        add_newline = true;
        palette = "lazyterm";
        palettes.lazyterm = theme.palette;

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
        c = theme.palette;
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
          hl = c.${theme.accent};
          "fg+" = c.text;
          "bg+" = c.surface1;
          "hl+" = c.${theme.accent};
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
  };
}
