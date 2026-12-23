{ lib, ... }: {
  den.aspects.gui.keepassxc = {
    homeLinux = {
      programs.keepassxc = {
        enable = true;
        settings = {
          General = {
            AutoTypeHideExpiredEntry = true;
            MinimizeOnOpenUrl = true;
          };
          Browser = {
            Enabled = true;
            AlwaysAllowAccess = true;
            BestMatchOnly = true;
            SearchInAllDatabases = true;
            UpdateBinaryPath = false;
          };
          GUI = {
            ColorPasswords = true;
            HidePasswords = true;
            MonospaceNotes = true;
            MinimizeOnClose = true;
            MinimizeOnStartup = true;
            MinimizeToTray = true;
            ShowExpiredEntriesOnDatabaseUnlockOffsetDays = 1;
            ShowTrayIcon = true;
            TrayIconAppearance = "monochrome";
          };
          PasswordGenerator = {
            Length = 30;
            SpecialChars = true;
          };
          Security = {
            ClearClipboardTimeout = 15;
            EnableCopyOnDoubleClick = true;
            IconDownloadFallback = true;
            LockDatabaseScreenLock = true;
          };
        };
      };
    };

    homeDarwin.programs.aerospace.settings.on-window-detected = lib.mkAfter [
      {
        "if".app-id = "org.keepassxc.keepassxc";
        run = "layout floating";
      }
    ];

    brew.casks = [ "keepassxc" ];
  };
}
