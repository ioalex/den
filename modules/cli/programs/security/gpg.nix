{
  den.aspects.cli.gpg = {
    homeManager =
      {
        config,
        lib,
        user,
        ...
      }:
      {
        programs.gpg = {
          enable = true;
          homedir = "${config.xdg.dataHome}/gnupg";
          settings = {
            no-greeting = true;
            no-escape-from-lines = true;
            default-key = lib.mkIf (user.signingKey != null) user.signingKey;
            keyserver = "hkps://keys.openpgp.org";
            auto-key-locate = "hkps://keys.openpgp.org";
            keyserver-options = "no-honor-keyserver-url";
            default-preference-list = "SHA512 SHA384 SHA256 SHA224 AES256 AES192 AES ZLIB BZIP2 ZIP Uncompressed";
            personal-digest-preferences = "SHA512 SHA384 SHA256 SHA224";
          };
        };

        services.gpg-agent = {
          enable = true;
          defaultCacheTtl = 3600;
          maxCacheTtl = 28800;
        };
      };

    homeLinux =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        # Graphical pinentry when the requesting session has a display, terminal
        # pinentry otherwise. gpg-agent runs pinentry with the
        # display variables of the session that last ran `updatestartuptty`, so
        # this reflects the client session rather than the desktop login.
        # Not keyed on the wayland-0 socket, which exists whenever the desktop is
        # logged in, even for headless SSH sessions.
        pinentryAuto = pkgs.writeShellScriptBin "pinentry-auto" ''
          if [ -n "''${DISPLAY:-}" ] || [ -n "''${WAYLAND_DISPLAY:-}" ]; then
            exec ${lib.getExe' pkgs.pinentry-gnome3 "pinentry-gnome3"} "$@"
          else
            exec ${lib.getExe' pkgs.pinentry-gnome3 "pinentry-tty"} "$@"
          fi
        '';
      in
      {
        services.gpg-agent = {
          pinentry = {
            package = pinentryAuto;
            program = "pinentry-auto";
          };

          # SSH agent emulation for headless SSH sessions only. Deliberately not
          # enableSshSupport, which would also point shells, systemd and D-Bus at
          # gpg-agent globally and take desktop sessions off gcr-ssh-agent.
          extraConfig = "enable-ssh-support";
        };

        # Same socket home-manager would create for enableSshSupport, reusing the
        # hashed path of the main gpg-agent socket (custom homedir).
        systemd.user.sockets.gpg-agent-ssh = {
          Unit = {
            Description = "GnuPG cryptographic agent (ssh-agent emulation)";
            Documentation = "man:gpg-agent(1) man:ssh-add(1) man:ssh-agent(1) man:ssh(1)";
          };

          Socket = {
            ListenStream =
              let
                main = config.systemd.user.sockets.gpg-agent.Socket.ListenStream;
              in
              lib.removeSuffix "S.gpg-agent" main + "S.gpg-agent.ssh";
            FileDescriptorName = "ssh";
            Service = "gpg-agent.service";
            SocketMode = "0600";
            DirectoryMode = "0700";
          };

          Install.WantedBy = [ "sockets.target" ];
        };
      };

    homeDarwin = { pkgs, ... }: { services.gpg-agent.pinentry.package = pkgs.pinentry_mac; };
  };
}
