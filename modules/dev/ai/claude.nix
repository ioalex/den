{ lib, ... }:
import ./_app.nix {
  name = "claude";
  pkg = "claude-desktop";
  cask = "claude";
  extra = {
    homeDarwin.programs.aerospace.settings.on-window-detected = lib.mkAfter [
      {
        "if".app-id = "com.anthropic.claudefordesktop";
        run = "move-node-to-workspace 3";
      }
    ];
  };
}
