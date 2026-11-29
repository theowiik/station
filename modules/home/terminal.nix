# kitty, the terminal the keybinds open.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  theme = osConfig.my.theme;
  c = theme.palette;
  accent = c.${theme.accent};

  # Tab title pieces for kitty: a text color ({fmt.fg._rrggbb}), and the bell
  # and activity marks in red after the title.
  fg = color: "{fmt.fg._${lib.removePrefix "#" color}}";
  bell = " ${fg c.red}{bell_symbol}{activity_symbol}";

  # The kitty defaults worth knowing. kitty calls a split a "window"; a real
  # window is an "OS window".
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

  # The 16 terminal colors from the shared palette. The bright colors are the
  # lighter shade of each where the palette has one.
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
lib.mkIf osConfig.my.desktop.enable {
  home.packages = [ kittyHelp ];

  programs.kitty = {
    enable = true;
    shellIntegration.enableZshIntegration = true;
    font = {
      # The Mono variant of the Nerd Font ("... Nerd Font Mono", same
      # package): its icons are sized to one cell, so icons in `ls` get even
      # gaps. The other variant has wide icons that kitty stretches into the
      # space after them. Waybar and the rest keep the bigger icons.
      name = "${theme.fonts.mono.name} Mono";
      # Victor Mono is narrow, so a bit bigger than the rest of the desktop.
      size = theme.fonts.size + 2;
    };
    settings = {
      window_padding_width = 8;
      # niri and Hyprland tile the windows, so no title bar.
      hide_window_decorations = true;
      mouse_hide_wait = -1; # hide the pointer while typing

      # Tabs in a sidebar on the left, shown once there are two or more. Flat
      # rows: the current tab is lighter, bold and marked with an accent bar on
      # the left; the others blend into the sidebar with a dimmed number.
      tab_bar_edge = "left";
      tab_bar_style = "separator";
      tab_bar_background = c.mantle;
      active_tab_foreground = c.text;
      active_tab_background = c.surface1;
      active_tab_font_style = "bold";
      inactive_tab_foreground = c.overlay2;
      inactive_tab_background = c.mantle;
      inactive_tab_font_style = "normal";
      active_tab_title_template = "${fg accent}▌{fmt.fg.tab} {index}  {title}${bell}";
      # Starts with a color code: kitty drops leading spaces from a setting,
      # and these two line the title up with the active tab's.
      tab_title_template = "{fmt.fg.tab}  ${fg c.overlay0}{index}{fmt.fg.tab}  {title}${bell}";

      foreground = c.text;
      background = c.base;
      cursor = accent;
      cursor_text_color = c.base;
      selection_foreground = c.text;
      selection_background = c.surface2;
    }
    // lib.listToAttrs (lib.imap0 (i: color: lib.nameValuePair "color${toString i}" color) ansi);
  };
}
