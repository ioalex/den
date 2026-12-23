{ den, lib, ... }: {
  den.aspects.documents.obsidian = {
    includes = [ (den.batteries.unfree [ "obsidian" ]) ];

    homeLinux = {
      programs.obsidian = {
        enable = true;
        cli.enable = true;

        defaultSettings.app = {
          alwaysUpdateLinks = true;
          spellcheck = true;
        };
      };
    };

    homeDarwin.programs.aerospace.settings.on-window-detected = lib.mkAfter [
      {
        "if".app-id = "md.obsidian";
        run = "move-node-to-workspace 4";
      }
    ];

    brew.casks = [ "obsidian" ];
  };
}
