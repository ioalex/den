{
  config,
  den,
  inputs,
  ...
}:
let
  hostname = "iris";
  username = config.vars.username;
in
{
  den.hosts.${hostname} = {
    system = "x86_64-linux";
    instantiate = inputs.nixpkgs-nixos.lib.nixosSystem;
    users.${username} = { };
    ageKey = "age1vzalp4y59kup9gdhzkpg7jxygphxff2jy6fhyl25msnq03xx3u4qvtdr9n";

    settings = {
      storage.vpsLayout.disk = "/dev/vda";
      networking.networkd.sops = {
        enable = true;
        extraAddresses = [ "network-ipv6-extra-address" ];
      };
    };
  };

  den.aspects.${hostname} = {
    includes = with den.aspects; [
      profiles.hosts.vps
      # networking.tailscaleAutoJoin
    ];

    excludes = den.aspects.profiles.hosts.vps.excludes;

    nixos.system.stateVersion = "27.05";
  };
}
