{ inputs, lib, ... }: {
  flake-file.inputs.nixcord.url = "github:4evy/nixcord";

  den.aspects.messaging.discord = {
    homeDarwin.programs.aerospace.settings.on-window-detected = lib.mkAfter [
      {
        "if".app-id = "dev.vencord.vesktop";
        run = "move-node-to-workspace 9";
      }
    ];

    homeManager = {
      imports = [ inputs.nixcord.homeModules.nixcord ];

      programs.nixcord = {
        enable = true;
        vesktop.enable = true;
        config = {
          autoUpdate = true;
          autoUpdateNotification = true;
          useQuickCss = true;
          enabledThemeLinks = [
            "https://raw.githubusercontent.com/shvedes/discord-gruvbox/refs/heads/main/gruvbox-dark.theme.css"
          ];
          frameless = true;
          plugins = {
            accountPanelServerProfile.enable = true;
            betterSettings.enable = true;
            characterCounter.enable = true;
            clearUrls.enable = true;
            crashHandler.enable = true;
            disableDeepLinks.enable = true;
            fullSearchContext.enable = true;
            onePingPerDm.enable = true;
            pictureInPicture.enable = true;
            replaceGoogleSearch = {
              enable = true;
              replacementEngine = "DuckDuckGo";
            };
            silentTyping.enable = true;
            webContextMenus.enable = true;
            webKeybinds.enable = true;
            webScreenShareFixes.enable = true;
          };
        };
      };
    };
  };
}
