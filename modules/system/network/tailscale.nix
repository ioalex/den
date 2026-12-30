{
  den.aspects.networking = {
    tailscale = {
      nixos = { lib, ... }: {
        services.tailscale = {
          enable = true;
          openFirewall = true;
          useRoutingFeatures = lib.mkDefault "client";
        };
        networking.firewall = {
          trustedInterfaces = [ "tailscale0" ];
          checkReversePath = "loose";
        };
      };
      persist.directories = [
        {
          directory = "/var/lib/tailscale";
          mode = "0700";
        }
      ];
      brew.casks = [ "tailscale-app" ];
    };

    # Joins the tailnet on first boot with tailscale-auth-key from the host's sops file.
    # No extraUpFlags, matching the plain `tailscale up` the other hosts use.
    tailscaleAutoJoin.nixos = { config, ... }: {
      sops.secrets.tailscale-auth-key = { };
      services.tailscale.authKeyFile = config.sops.secrets.tailscale-auth-key.path;
    };
  };

  den.aspects.networking.tailscaleExitNode.nixos = { pkgs, ... }: {
    services.tailscale = {
      useRoutingFeatures = "both";
      extraSetFlags = [ "--advertise-exit-node" ];
    };

    # https://tailscale.com/kb/1320/performance-best-practices
    networking.networkmanager.dispatcherScripts = [
      {
        type = "basic";
        source = pkgs.writeShellScript "tailscale-udp-gro" ''
          iface="$1"
          action="$2"
          [ "$action" = up ] || exit 0
          [ -e "/sys/class/net/$iface/device" ] || exit 0
          ${pkgs.ethtool}/bin/ethtool -K "$iface" rx-udp-gro-forwarding on rx-gro-list off || true
          exit 0
        '';
      }
    ];
  };
}
