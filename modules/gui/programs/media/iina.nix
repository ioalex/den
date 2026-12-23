{ lib, ... }: {
  den.aspects.gui.iina = {
    brew.casks = [ "iina" ];

    homeDarwin.programs.aerospace.settings.on-window-detected = lib.mkAfter [
      {
        "if".app-id = "com.colliderli.iina";
        run = "layout floating";
      }
    ];
  };
}
