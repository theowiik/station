{
  lib,
  pkgs,
  osConfig,
  ...
}:
lib.mkIf osConfig.my.devtools.enable {
  programs.git = {
    enable = true;
    # Home Manager owns the git config, so set things here.
    settings = {
      user.name = "Theo Wiik";
      user.email = "theo.le.wiik@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = true;
    };
  };

  # Log in once with `gh auth login`.
  programs.gh = {
    enable = true;
    settings.git_protocol = "https";
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  programs.mise.enable = true;

  home.packages = with pkgs; [
    ripgrep
    fd
    jq
    btop
    gdu
    tree
    chafa
    file
    git-crypt # unlocks fonts/
    gnumake
    unzip
    nil
    nixfmt
    uv
    # Its wrapper sets LD_LIBRARY_PATH, which breaks tools Claude runs, so
    # ~/.claude/settings.json clears it for them.
    claude-code
    codex
    t3code
  ];
}
