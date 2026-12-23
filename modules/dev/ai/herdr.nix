{ inputs, ... }: {
  flake-file.inputs.herdr-nix = {
    url = "github:herdrdev/herdr-nix";
    inputs.nixpkgs.autoFollow = false;
  };

  den.aspects.dev.herdr.homeManager = { pkgs, ... }: {
    home.packages = [ inputs.herdr-nix.packages.${pkgs.stdenv.hostPlatform.system}.default ];

    xdg.configFile."herdr/config.toml".source = (pkgs.formats.toml { }).generate "herdr-config.toml" {
      # skip first run setup, which would try to rewrite the read-only nix store symlink
      onboarding = false;
      update.version_check = false;
      theme.auto_switch = true;
      keys = {
        prefix = "ctrl+a";
        last_pane = "prefix+a";
        next_agent = "prefix+.";
        previous_agent = "prefix+,";
        clear_pane = "prefix+ctrl+l";
        command = [
          {
            key = "prefix+g";
            type = "popup";
            command = "gitui";
            description = "gitui";
            width = "85%";
            height = "85%";
          }
          {
            key = "prefix+t";
            type = "popup";
            command = "exec \"\${SHELL:-sh}\"";
            description = "scratch shell";
            width = "85%";
            height = "85%";
          }
        ];
      };
      ui = {
        toast.delivery = "terminal";
        sound.enabled = false;
        agent_panel_sort = "priority";
        show_agent_labels_on_pane_borders = true;
        prompt_new_tab_name = false;
        hide_tab_bar_when_single_tab = true;
      };
    };
  };
}
