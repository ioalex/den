{ den, ... }:
let
  inherit (den.aspects) dev profiles;
in
{
  den.aspects.profiles.users.vps = {
    includes = [
      profiles.users.cli

      # vcs
      dev.git
      dev.delta
      dev.gh
      dev.gitui
      dev.ghq
      dev.gfold
      dev.commitizen

      # runtimes
      dev.node
      dev.python

      # editor
      dev.nvim

      # tools
      dev.direnv
      dev.tokei

      # containers
      dev.ducker

      # ai (terminal agents only)
      dev.claudeCode
      dev.codex
      dev.grok
      dev.antigravityCli
      dev.herdr
    ];

    homeManager = { pkgs, ... }: {
      home = {
        packages = with pkgs; [
          just
          difftastic # git's diff.external
          forgejo-cli
          nixfmt
          shellcheck
          shfmt
        ];

        # fewer plugins, language servers and parsers, see _nvim/lua/server.lua
        sessionVariables.NVIM_SERVER = "1";
      };
    };
  };
}
