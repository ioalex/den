{ inputs, ... }: {
  flake-file.inputs.neovim-nightly-overlay = {
    url = "github:nix-community/neovim-nightly-overlay";
    inputs.nixpkgs.autoFollow = false;
  };

  den.aspects.dev.nvim = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        neovim = pkgs.symlinkJoin {
          name = "neovim-nightly-with-providers";
          paths = [ inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          postBuild = ''
            wrapProgram $out/bin/nvim \
              --set NVIM_PYTHON3_HOST_PROG ${python3Env}/bin/python3 \
              --set NVIM_NODE_HOST_PROG ${pkgs.neovim-node-client}/bin/neovim-node-host
          '';
          meta.mainProgram = "nvim";
        };
        # remote plugin providers, passed to _nvim via env so a stale pynvim on PATH can't shadow them
        python3Env = pkgs.python3.withPackages (ps: [ ps.pynvim ]);
      in
      {
        home = {
          packages = [
            neovim
            pkgs.tree-sitter
            pkgs.imagemagick # required by snacks.nvim
          ];

          sessionVariables = {
            EDITOR = "nvim";
            VISUAL = "nvim";
          };

          # bootstrap lazy.nvim plugins on every switch, pin to lazy-lock and build plugins
          activation.nvimPlugins =
            let
              # run every plugin's build hook and wait for the ensure-installed treesitter parsers
              buildScript = pkgs.writeText "nvim-bootstrap-build.lua" ''
                local names = {}
                for name, plugin in pairs(require("lazy.core.config").plugins) do
                  if plugin.build then
                    table.insert(names, name)
                  end
                end
                require("lazy").build({ wait = true, plugins = names })
                require("nvim-treesitter").install(Config.ts_parsers_ensure_install):wait(600000)
              '';
              nvim = lib.getExe neovim;
            in
            lib.hm.dag.entryAfter [ "linkGeneration" ] ''
              export PATH="${
                lib.makeBinPath [
                  pkgs.git
                  pkgs.gcc
                  pkgs.gnumake
                  pkgs.curl
                  pkgs.gnutar
                  pkgs.gzip
                  pkgs.jq
                  pkgs.tree-sitter
                ]
              }:$PATH"
              # the shell's variables aren't set yet when a machine is first installed
              export NVIM_SERVER="${config.home.sessionVariables.NVIM_SERVER or ""}"
              lock="${config.xdg.configHome}/nvim/lazy-lock.json"
              server="${config.xdg.configHome}/nvim/lua/server.lua"
              lazydir="${config.xdg.dataHome}/nvim/lazy"

              # print the first plugin in lazy-lock.json that isn't installed
              missing_plugin() {
                for p in $(jq -r 'keys[]' "$lock"); do
                  [ -d "$lazydir/$p" ] && continue
                  # server.lua lists the plugins that servers leave out
                  [ "$NVIM_SERVER" = 1 ] && grep -qF "\"$p\"" "$server" && continue
                  echo "$p"
                  return
                done
              }

              if [ ! -e "$lock" ]; then
                warnEcho "nvim: $lock not found, plugins were not installed"
              elif [ -n "$(missing_plugin)" ]; then
                # NVIM_BOOTSTRAP makes lazy install missing plugins at startup, before any init/config
                NVIM_BOOTSTRAP=1 run ${nvim} --headless "+Lazy! restore" +qa || true
                run ${nvim} --headless "+luafile ${buildScript}" +qa || true
                [ -z "$(missing_plugin)" ] || warnEcho "nvim: $(missing_plugin) is still not installed"
              fi
            '';
        };

        xdg = {
          configFile = {
            nvim = config.dots.live "modules/dev/editors/_nvim";
          };
        };
      };

    homeLinux = { pkgs, ... }: {
      home.packages = [
        pkgs.gcc
        pkgs.gnumake
        pkgs.unzip
      ];

      xdg.desktopEntries.nvim = {
        name = "Neovim";
        genericName = "Text Editor";
        exec = "foot -e nvim %F";
        terminal = false;
        mimeType = [ "text/plain" ];
        categories = [
          "Utility"
          "TextEditor"
        ];
      };
    };

    provides.to-hosts.nixos.programs.nix-ld.enable = true;
  };
}
