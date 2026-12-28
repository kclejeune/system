{ config, inputs, ... }:
let
  flakeCfg = config;
in
{
  flake.homeModules.default =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      imports = [
        inputs.nix-index-database.homeModules.nix-index
        flakeCfg.flake.homeModules.atuin
        flakeCfg.flake.homeModules.bat
        flakeCfg.flake.homeModules.clipboard
        flakeCfg.flake.homeModules.desktop-flag
        flakeCfg.flake.homeModules.dev
        flakeCfg.flake.homeModules.direnv
        flakeCfg.flake.homeModules.dotfiles
        flakeCfg.flake.homeModules.email
        flakeCfg.flake.homeModules.fzf
        flakeCfg.flake.homeModules.mr-boxington
        flakeCfg.flake.homeModules.git
        flakeCfg.flake.homeModules.herdr
        flakeCfg.flake.homeModules.identity
        flakeCfg.flake.homeModules.nushell
        flakeCfg.flake.homeModules.nvim
        flakeCfg.flake.homeModules.shell
        flakeCfg.flake.homeModules.ssh
        flakeCfg.flake.homeModules.t3code-service
        flakeCfg.flake.homeModules.tldr
        flakeCfg.flake.homeModules.tmux
        flakeCfg.flake.homeModules.yazi
        flakeCfg.flake.homeModules.nixpkgs
        flakeCfg.flake.homeModules.launchd
      ];

      home.stateVersion = "26.05";

      fonts.fontconfig.enable = true;

      programs = {
        home-manager.enable = true;
        # delta is the pager, so piped `git diff` stays plain; difftastic is only a
        # difftool, never diff.external, which breaks every line-oriented consumer.
        # difftastic.git.enable stays off: HM wrongly asserts it conflicts with delta
        # even in difftool mode, so git.nix wires it by hand.
        difftastic.enable = true;
        delta = {
          enable = true;
          enableGitIntegration = true;
          options = {
            navigate = true;
            line-numbers = true;
            hyperlinks = true;
          };
        };
        dircolors.enable = true;
        eza = {
          enable = true;
          extraOptions = [
            "--group-directories-first"
            "--git"
          ];
        };
        fastfetch.enable = true;
        go.enable = true;
        gpg.enable = true;
        btop.enable = true;
        htop.enable = true;
        jq.enable = true;
        k9s = {
          enable = true;
          settings.refreshRate = 1;
        };
        lazygit = {
          enable = true;
          settings = {
            git.useExternalDiffGitConfig = true;
            git.overrideGpg = true;
            update.method = "never";
          };
        };
        lazysql.enable = true;
        less.enable = true;
        man.enable = true;
        nix-your-shell = {
          enable = true;
          nix-output-monitor.enable = false;
        };
        nh = {
          enable = true;
          flake = lib.mkDefault "${config.home.homeDirectory}/.nixpkgs";
        };
        nix-index.enable = true;
        nix-index-database.comma.enable = true;
        pandoc.enable = true;
        ripgrep.enable = true;
        starship.enable = true;
        yt-dlp.enable = true;
        yt-dlp.package = pkgs.multiverse.tip.yt-dlp;
      };
    };
}
