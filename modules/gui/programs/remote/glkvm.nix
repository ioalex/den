{ lib, ... }: {
  den.aspects.gui.glkvm = {
    brew.casks = [ "glkvm" ];
    provides.to-users.homeDarwin.programs.aerospace.settings.on-window-detected = lib.mkAfter [
      {
        "if".app-id = "com.glinet.kvmdesk";
        run = "move-node-to-workspace 4";
      }
    ];
  };
}
