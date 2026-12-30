{ den, lib, ... }:
let
  inherit (den.aspects)
    cli
    maintenance
    networking
    profiles
    services
    storage
    ;
in
{
  den.aspects.profiles.hosts.vps = {
    includes = [
      profiles.hosts.server

      storage.vpsLayout
      networking.networkd
    ];

    #   den.aspects.<host>.excludes = den.aspects.profiles.hosts.vps.excludes;
    excludes = [
      networking.avahi
      maintenance.firmware

      profiles.users.gui
      profiles.users.dev
      services.syncthing
      cli.bashmount
      cli.wavemon
      cli.atuin

      # media and desktop tools
      cli.cava
      cli.rmpc
      cli.rtorrent
      cli.mnamer
      cli.yt-dlp
    ];

    nixos = { modulesPath, pkgs, ... }: {
      # virtio initrd modules for a KVM guest
      imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];

      boot = {
        # LTS kernel, beats the mkDefault linuxPackages_latest in profiles.hosts.base
        kernelPackages = lib.mkOverride 900 pkgs.linuxPackages;

        # systemd-boot from the removable EFI/BOOT/BOOTX64.EFI path; don't rely on VPS NVRAM
        loader.efi.canTouchEfiVariables = lib.mkForce false;
      };

      services = {
        qemuGuest.enable = true;

        # virtio disks have no SMART data
        smartd.enable = lib.mkForce false;
      };
    };

    provides.to-users.includes = [ profiles.users.vps ];
  };
}
