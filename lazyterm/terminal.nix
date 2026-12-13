# kitty and the fastfetch greeting. Works without NixOS too.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  theme = config.my.theme;
  c = theme.palette;
  accent = c.${theme.accent};

  # The lazyterm mascot, in figlet's mini font. $1 is the accent color.
  logo = pkgs.writeText "lazyterm-logo" ''
    $1| _._  _|_ _ ._._ _
    |(_|/_\/|_(/_| | | |
          /
  '';

  # Tab title pieces: a text color, and red bell/activity marks.
  fg = color: "{fmt.fg._${lib.removePrefix "#" color}}";
  bell = " ${fg c.red}{bell_symbol}{activity_symbol}";

  # kitty calls a split a "window".
  kittyHelp = pkgs.writeShellScriptBin "kitty-help" ''
    if [ -t 1 ]; then b=$'\e[1m'; d=$'\e[2m'; r=$'\e[0m'; else b= d= r=; fi
    cat <<EOF
    ''${b}kitty''${r}  every shortcut is Ctrl+Shift plus a key

    ''${b}Tabs''${r} ''${d}(the sidebar on the left, from two tabs)''${r}
      T                 new tab
      Q                 close tab
      Right / Left      next / previous tab (Ctrl+Tab, Ctrl+Shift+Tab too)
      .  ,              move the tab down / up
      Alt+T             rename the tab

    ''${b}Splits''${r} ''${d}(kitty calls them windows)''${r}
      Enter             new split
      W                 close split
      ]  [              next / previous split
      1-9               go to split 1-9
      L                 next layout (how the splits are arranged)
      R                 resize the split

    ''${b}Scrollback''${r}
      Up / Down, PgUp / PgDn   scroll
      Z / X             previous / next prompt
      G                 last command's output in a pager
      H                 all scrollback in a pager
      /                 search the scrollback

    ''${b}Other''${r}
      C / V             copy / paste
      E                 pick a link on screen and open it
      N                 new kitty window
      =  -  Backspace   bigger / smaller / reset font
    EOF
  '';

  ansi = [
    c.surface2
    c.red
    c.green
    c.yellow
    c.blue
    c.mauve
    c.teal
    c.subtext1
    c.overlay1
    c.maroon
    c.green
    c.yellow
    c.lavender
    c.mauve
    c.sky
    c.text
  ];
in
{
  options.lazyterm.terminal.enable = lib.mkEnableOption "kitty and the fastfetch greeting";

  config = lib.mkIf config.lazyterm.terminal.enable {
    home.packages = [
      kittyHelp
    ];

    programs.fastfetch = {
      enable = true;
      settings = {
        logo = {
          type = "file";
          source = "${logo}";
          color."1" = accent;
          padding.right = 2;
        };
        display.separator = "  ";
        modules = [
          "title"
          {
            type = "os";
            key = "󱄅";
            keyColor = "blue";
          }
          {
            type = "wm";
            key = "󰖭";
            keyColor = "magenta";
          }
          {
            type = "shell";
            key = "󰆍";
            keyColor = "green";
          }
          {
            type = "uptime";
            key = "󰔟";
            keyColor = "yellow";
          }
          {
            type = "memory";
            key = "󰍛";
            keyColor = "cyan";
          }
          "break"
          {
            type = "colors";
            symbol = "circle";
          }
        ];
      };
    };
    programs.zsh.initContent = ''
      [[ $TERM == xterm-kitty ]] && fastfetch
    '';

    programs.kitty = {
      enable = true;
      shellIntegration.enableZshIntegration = true;
      font = {
        # The Mono variant has one-cell icons, so `ls` gets even gaps.
        name = "${theme.fonts.mono.name} Mono";
        size = theme.fonts.size + 2;
        # Installed here too, for machines without a system font setup.
        inherit (theme.fonts.mono) package;
      };
      settings = {
        window_padding_width = 8;
        # On macOS, hiding everything also takes away resizing.
        hide_window_decorations = if pkgs.stdenv.hostPlatform.isDarwin then "titlebar-only" else true;
        mouse_hide_wait = -1;

        tab_bar_edge = "left";
        tab_bar_style = "separator";
        tab_bar_background = c.mantle;
        active_tab_foreground = c.crust;
        active_tab_background = accent;
        active_tab_font_style = "bold";
        inactive_tab_foreground = c.overlay2;
        inactive_tab_background = c.mantle;
        inactive_tab_font_style = "normal";
        bell_on_tab = "󰂞 ";
        tab_activity_symbol = "󰐾 ";
        active_tab_title_template = "{fmt.fg.tab} 󰄛 {index}  {title}${bell}";
        # Starts with a color code, since kitty drops leading spaces.
        tab_title_template = "{fmt.fg.tab}   ${fg c.overlay0}{index}{fmt.fg.tab}  {title}${bell}";

        foreground = c.text;
        background = c.base;
        # Compositors that blur show it through.
        background_opacity = "0.9";
        cursor = accent;
        cursor_text_color = c.base;
        cursor_shape = "beam";
        cursor_blink_interval = "0.6 ease-in-out";
        cursor_trail = 3;
        cursor_trail_decay = "0.1 0.4";
        cursor_trail_start_threshold = 2;
        cursor_trail_color = c.pink;
        selection_foreground = c.text;
        selection_background = c.surface2;
      }
      // lib.listToAttrs (lib.imap0 (i: color: lib.nameValuePair "color${toString i}" color) ansi);
    };
  };
}
