{ lib, ... }:
let
  inherit (lib) mkOption types;
  staticFamily =
    family: address: gateway:
    mkOption {
      type = types.nullOr (
        types.submodule {
          options = {
            address = mkOption {
              type = types.nonEmptyStr;
              example = address;
              description = "Static ${family} address with prefix length.";
            };
            gateway = mkOption {
              type = types.nonEmptyStr;
              example = gateway;
              description = "Default ${family} gateway.";
            };
          };
        }
      );
      default = null;
      description = "Static ${family} configuration; null uses DHCP.";
    };
in
{
  # systemd-networkd on the physical uplink, DHCP unless a static address is set.
  den.aspects.networking.networkd = {
    settings = {
      ipv4 = staticFamily "IPv4" "203.0.113.10/24" "203.0.113.1";
      ipv6 = staticFamily "IPv6" "2001:db8::10/64" "fe80::1";
      extraAddresses = mkOption {
        type = types.listOf types.nonEmptyStr;
        default = [ ];
        example = [ "2001:db8:1::a/128" ];
        description = "Extra static addresses (with prefix length) on the uplink, e.g. from a routed IPv6 subnet.";
      };
      sops = {
        enable = mkOption {
          type = types.bool;
          default = false;
          description = ''
            Read a static dual-stack uplink from the host's sops file instead of the plaintext
            ipv4/ipv6 settings: network-ipv4-address, network-ipv4-gateway, network-ipv6-address
            and network-ipv6-gateway. The .network file is rendered at activation time.
          '';
        };
        extraAddresses = mkOption {
          type = types.listOf types.nonEmptyStr;
          default = [ ];
          example = [ "network-ipv6-extra-address" ];
          description = "Names of further sops secrets that each hold an extra static address with prefix length.";
        };
      };
      dns = mkOption {
        type = types.listOf types.nonEmptyStr;
        default = [
          "1.1.1.1"
          "8.8.8.8"
        ];
        description = "DNS servers used when a static address is set.";
      };
    };

    nixos =
      { config, host, ... }:
      let
        acceptRA = ipv6 == null;
        addresses = map (s: s.address) statics ++ extras;
        cfg = host.settings.networking.networkd;
        content = lib.concatStringsSep "\n" (
          [
            "[Match]"
            "Kind=${matchConfig.Kind}"
            "Type=${matchConfig.Type}"
            ""
            "[Network]"
            "DHCP=${dhcp}"
            "IPv6AcceptRA=${lib.boolToString acceptRA}"
          ]
          ++ lines "Address" addresses
          ++ lines "DNS" dns
          ++ lib.concatMap (s: [
            ""
            "[Route]"
            "Gateway=${s.gateway}"
            "GatewayOnLink=true"
          ]) statics
          ++ [ "" ]
        );
        dhcp =
          if ipv4 == null && ipv6 == null then
            "yes"
          else if ipv4 == null then
            "ipv4"
          else if ipv6 == null then
            "ipv6"
          else
            "no";
        dns = lib.optionals (statics != [ ]) cfg.dns;
        extras = if useSops then map secret cfg.sops.extraAddresses else cfg.extraAddresses;
        ipv4 = if useSops then sopsFamily "ipv4" else cfg.ipv4;
        ipv6 = if useSops then sopsFamily "ipv6" else cfg.ipv6;
        lines = key: map (v: "${key}=${v}");
        # physical interfaces have no kind, so Docker bridges and tailscale0 are skipped
        matchConfig = {
          Type = "ether";
          Kind = "!*";
        };
        secret = name: config.sops.placeholder.${name};
        sopsFamily = family: {
          address = secret "network-${family}-address";
          gateway = secret "network-${family}-gateway";
        };
        statics = lib.filter (s: s != null) [
          ipv4
          ipv6
        ];
        template = config.sops.templates.${unit};
        unit = "10-uplink.network";
        useSops = cfg.sops.enable;
      in
      lib.mkMerge [
        {
          networking = {
            useNetworkd = true;
            useDHCP = false;
          };

          systemd.network = {
            enable = true;
            wait-online.anyInterface = true;
            networks = lib.optionalAttrs (!useSops) {
              "10-uplink" = {
                inherit dns matchConfig;
                DHCP = dhcp;
                address = addresses;
                routes = map (s: {
                  Gateway = s.gateway;
                  GatewayOnLink = true;
                }) statics;
                networkConfig.IPv6AcceptRA = acceptRA;
              };
            };
          };
        }

        (lib.optionalAttrs useSops {
          assertions = [
            {
              assertion = cfg.ipv4 == null && cfg.ipv6 == null && cfg.extraAddresses == [ ];
              message = "networking.networkd: leave ipv4, ipv6 and extraAddresses unset when sops.enable is on.";
            }
          ];

          sops = {
            secrets = lib.genAttrs (
              [
                "network-ipv4-address"
                "network-ipv4-gateway"
                "network-ipv6-address"
                "network-ipv6-gateway"
              ]
              ++ cfg.sops.extraAddresses
            ) (_: { });

            templates.${unit} = {
              inherit content;
              # systemd-networkd runs as systemd-network and must be able to read it
              owner = "root";
              group = "systemd-network";
              mode = "0440";
              reloadUnits = [ "systemd-networkd.service" ];
            };
          };

          environment.etc."systemd/network/${unit}".source = template.path;

          # The default activation script renders secrets before systemd starts. With systemd
          # activation, networkd (DefaultDependencies=no) could otherwise start first.
          systemd.services.systemd-networkd = lib.mkIf config.sops.useSystemdActivation {
            after = [ "sops-install-secrets.service" ];
            wants = [ "sops-install-secrets.service" ];
          };
        })
      ];
  };
}
