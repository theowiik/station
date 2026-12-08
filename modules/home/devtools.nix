# Command line development tools.
{
  lib,
  pkgs,
  osConfig,
  ...
}:
lib.mkIf osConfig.my.devtools.enable {
  programs.git = {
    enable = true;
    # Home Manager owns ~/.config/git/config, so `git config --global`
    # cannot write there; set things here instead.
    settings = {
      user.name = "Theo Wiik";
      user.email = "theo.le.wiik@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = true;
    };
  };

  # GitHub CLI. Also makes git use `gh auth` for https://github.com pushes and
  # pulls. Log in once with `gh auth login`.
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

  # Per-project tool versions (Node, Python, ...) from mise.toml, activated
  # in zsh.
  programs.mise.enable = true;

  home.packages = with pkgs; [
    ripgrep
    fd
    jq
    btop
    gdu # disk usage browser in the terminal (gdu ~)
    tree
    chafa # show images in the terminal (kitty supports real images)
    file
    git-crypt # decrypts the paid fonts in fonts/ (git-crypt unlock <key>)
    gnumake
    unzip
    nil # Nix language server
    nixfmt
    uv # Python package and project manager; mise.toml pins override it per project
    # unfree (modules/nixos/devtools.nix), from unstable (flake.nix).
    # Its wrapper exports LD_LIBRARY_PATH=<alsa-lib> (for voice input), which
    # every command Claude runs would inherit, breaking tools from other
    # nixpkgs revisions with "GLIBC_2.xx not found". ~/.claude/settings.json
    # sets "env": { "LD_LIBRARY_PATH": "" } so only Claude itself keeps it.
    # (Patching alsa-lib into the RPATH instead breaks the Bun binary.)
    claude-code
    codex # OpenAI's coding agent CLI, from unstable (flake.nix)
    t3code # GUI for coding agents, from unstable (flake.nix)
  ];
}
