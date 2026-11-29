# Zed color theme built from my.theme, so the editor matches GTK, the shell
# and the terminal. Same roles as modules/home/theme.nix: base for the
# editor, mantle for panels and bars, surface0-2 for raised and hovered
# elements. Terminal colors are the ones in modules/home/terminal.nix.
#
# Format: https://zed.dev/docs/extensions/themes
theme:
let
  p = theme.palette;
  accent = p.${theme.accent};

  # Append an alpha channel: `alpha p.red "1a"` is red at 10 %.
  alpha = color: a: color + a;

  # Status colors (errors, git states, ...): text, a faint background and a
  # border.
  status = name: color: {
    ${name} = color;
    "${name}.background" = alpha color "1a";
    "${name}.border" = alpha color "4d";
  };

  # Collaborator cursors in Zed; the first one is your own cursor and
  # selection.
  player = color: {
    cursor = color;
    background = color;
    selection = alpha color "3d";
  };

  # One syntax highlight.
  hl = color: { inherit color; };
  italic = color: {
    inherit color;
    font_style = "italic";
  };
  bold = color: {
    inherit color;
    font_weight = 700;
  };
in
{
  "$schema" = "https://zed.dev/schema/themes/v0.2.0.json";
  inherit (theme) name;
  author = "station";
  themes = [
    {
      inherit (theme) name;
      appearance = "dark";
      style = {
        # Window and surfaces
        background = p.mantle;
        "surface.background" = p.mantle;
        "elevated_surface.background" = p.surface0; # menus, popovers, the command palette
        "panel.background" = p.mantle;
        "status_bar.background" = p.mantle;
        "title_bar.background" = p.mantle;
        "title_bar.inactive_background" = p.mantle;
        "toolbar.background" = p.base;
        "tab_bar.background" = p.mantle;
        "tab.inactive_background" = p.mantle;
        "tab.active_background" = p.base;
        "drop_target.background" = alpha accent "33";

        # Borders
        border = p.surface1;
        "border.variant" = p.surface0;
        "border.focused" = accent;
        "border.selected" = alpha accent "66";
        "border.transparent" = "#00000000";
        "border.disabled" = p.surface0;

        # Buttons, list rows and other elements
        "element.background" = p.surface0;
        "element.hover" = p.surface1;
        "element.active" = p.surface2;
        "element.selected" = p.surface2;
        "element.disabled" = p.surface0;
        "ghost_element.background" = "#00000000";
        "ghost_element.hover" = p.surface1;
        "ghost_element.active" = p.surface2;
        "ghost_element.selected" = p.surface2;
        "ghost_element.disabled" = p.surface0;

        # Text and icons
        text = p.text;
        "text.muted" = p.subtext0;
        "text.placeholder" = p.overlay1;
        "text.disabled" = p.overlay0;
        "text.accent" = accent;
        icon = p.text;
        "icon.muted" = p.subtext0;
        "icon.placeholder" = p.overlay1;
        "icon.disabled" = p.overlay0;
        "icon.accent" = accent;
        "link_text.hover" = accent;

        # Scrollbars
        "scrollbar.thumb.background" = alpha p.text "26";
        "scrollbar.thumb.hover_background" = alpha p.text "40";
        "scrollbar.thumb.border" = "#00000000";
        "scrollbar.track.background" = "#00000000";
        "scrollbar.track.border" = "#00000000";

        # Editor
        "editor.background" = p.base;
        "editor.foreground" = p.text;
        "editor.gutter.background" = p.base;
        "editor.subheader.background" = p.mantle;
        "editor.active_line.background" = alpha p.surface0 "bf";
        "editor.highlighted_line.background" = p.surface0;
        "editor.line_number" = p.overlay0;
        "editor.active_line_number" = p.subtext1;
        "editor.hover_line_number" = p.subtext0;
        "editor.invisible" = p.surface2;
        "editor.wrap_guide" = alpha p.text "0d";
        "editor.active_wrap_guide" = alpha p.text "1a";
        "editor.document_highlight.read_background" = alpha accent "1a";
        "editor.document_highlight.write_background" = alpha p.surface2 "99";
        "search.match_background" = alpha accent "4d";
        "search.active_match_background" = alpha p.peach "66";

        # Git
        "version_control.added" = p.green;
        "version_control.modified" = p.yellow;
        "version_control.deleted" = p.red;
        "version_control.word_added" = alpha p.green "40";
        "version_control.word_deleted" = alpha p.red "40";
        "version_control.conflict_marker.ours" = alpha p.green "1a";
        "version_control.conflict_marker.theirs" = alpha accent "1a";

        # Terminal, the same colors as Ghostty
        "terminal.background" = p.base;
        "terminal.foreground" = p.text;
        "terminal.bright_foreground" = p.text;
        "terminal.dim_foreground" = p.subtext0;
        "terminal.ansi.black" = p.surface2;
        "terminal.ansi.red" = p.red;
        "terminal.ansi.green" = p.green;
        "terminal.ansi.yellow" = p.yellow;
        "terminal.ansi.blue" = p.blue;
        "terminal.ansi.magenta" = p.mauve;
        "terminal.ansi.cyan" = p.teal;
        "terminal.ansi.white" = p.subtext1;
        "terminal.ansi.bright_black" = p.overlay1;
        "terminal.ansi.bright_red" = p.maroon;
        "terminal.ansi.bright_green" = p.green;
        "terminal.ansi.bright_yellow" = p.yellow;
        "terminal.ansi.bright_blue" = p.lavender;
        "terminal.ansi.bright_magenta" = p.mauve;
        "terminal.ansi.bright_cyan" = p.sky;
        "terminal.ansi.bright_white" = p.text;

        # Rainbow brackets and indent guides
        accents = with p; [
          blue
          mauve
          peach
          green
          teal
          pink
        ];

        players = map player (
          with p;
          [
            accent
            mauve
            peach
            green
            teal
            maroon
            yellow
            pink
          ]
        );

        # Code, in the palette's GitHub-dark style
        syntax = {
          comment = italic p.overlay2;
          "comment.doc" = italic p.subtext0;
          keyword = hl p.maroon;
          preproc = hl p.maroon;
          operator = hl p.subtext1;
          punctuation = hl p.subtext0;
          "punctuation.bracket" = hl p.subtext1;
          "punctuation.delimiter" = hl p.subtext0;
          "punctuation.list_marker" = hl accent;
          "punctuation.markup" = hl p.maroon;
          "punctuation.special" = hl p.maroon;
          function = hl p.mauve;
          constructor = hl p.mauve;
          type = hl p.peach;
          enum = hl p.peach;
          variant = hl p.blue;
          namespace = hl p.subtext1;
          variable = hl p.text;
          "variable.parameter" = hl p.flamingo;
          "variable.special" = hl p.maroon; # self, this
          property = hl p.sapphire;
          attribute = hl p.blue;
          label = hl p.blue;
          constant = hl p.blue;
          number = hl p.blue;
          boolean = hl p.blue;
          string = hl p.lavender;
          "string.escape" = hl p.sky;
          "string.regex" = hl p.sky;
          "string.special" = hl p.sky;
          "string.special.symbol" = hl p.sky;
          tag = hl p.green;
          selector = hl p.green;
          "selector.pseudo" = hl p.mauve;
          embedded = hl p.text;
          primary = hl p.text;
          # Markdown and other markup
          title = bold p.blue;
          emphasis = italic p.text;
          "emphasis.strong" = bold p.text;
          link_text = hl p.blue;
          link_uri = italic p.sky;
          "text.literal" = hl p.lavender;
          "diff.plus" = hl p.green;
          "diff.minus" = hl p.red;
          # Inline hints and edit predictions
          hint = italic p.overlay2;
          predictive = italic p.overlay1;
        };
      }
      // status "error" p.red
      // status "warning" p.peach
      // status "success" p.green
      // status "info" p.sapphire
      // status "hint" p.overlay2
      // status "predictive" p.overlay1
      // status "created" p.green
      // status "modified" p.yellow
      // status "deleted" p.red
      // status "renamed" accent
      // status "conflict" p.peach
      // status "hidden" p.overlay1
      // status "ignored" p.overlay1
      // status "unreachable" p.subtext0;
    }
  ];
}
