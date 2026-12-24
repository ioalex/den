{ den, ... }:
let
  inherit (den.aspects) dev;
in
{
  den.aspects.profiles.users.dev = {
    includes = with dev; [
      # editors
      nvim
      emacs
      zed
      vscodium

      # vcs
      git
      delta
      gh
      gh-dash
      gitui
      gfold
      commitizen
      ghq

      # languages and toolchains
      c
      node
      python
      go
      rust
      lua
      stylua
      markdown
      prettier

      # tools
      direnv
      zeal
      ovw
      tokei

      # containers
      ducker

      # ai
      claudeCode
      claude
      codex
      chatgpt
      grok
      grokBot
      antigravityCli
      herdr

    ];

    homeManager = { pkgs, ... }: {
      home.packages = with pkgs; [
        difftastic
        prek
        forgejo-cli
        hut
        tree-sitter
        treefmt
        nixfmt
        csharpier
        checkbashisms
        shellcheck
        shfmt
        pandoc
        tectonic-unwrapped
        tex-fmt
        just
      ];
    };
  };
}
