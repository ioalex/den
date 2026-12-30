{ den, lib, ... }:
let
  opts = [
    "compress=zstd:1"
    "noatime"
  ];
  subvol = mountpoint: {
    inherit mountpoint;
    mountOptions = opts;
  };
in
{
  # Disk layout for a single-disk VPS. Unlike storage.btrfsLayout it takes a
  # plain device path, because virtio disks often have no serial or by-id name.
  # UEFI only: a GPT with an ESP for the default systemd-boot.
  den.aspects.storage.vpsLayout.settings.disk = lib.mkOption {
    type = lib.types.strMatching "/dev/.+";
    default = "/dev/vda";
    example = "/dev/sda";
    description = "Disk disko lays out on the VPS (check with lsblk before installing).";
  };

  den.aspects.storage.vpsLayout.includes = [
    den.aspects.storage.disko

    (
      { host, ... }:
      let
        inherit (host.settings.storage.vpsLayout) disk;
      in
      {
        nixos = {
          # Read by just new-host, which refuses hosts without a serial.
          system.build.installGuard.serial = null;

          assertions = [
            {
              assertion = !host.settings.storage.impermanence.enable;
              message = "storage.vpsLayout has no /persist subvolume; leave settings.storage.impermanence.enable off.";
            }
          ];

          disko.devices.disk.nixos = {
            type = "disk";
            device = disk;
            content = {
              type = "gpt";
              partitions = {
                ESP = {
                  size = "1G";
                  type = "EF00";
                  content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot";
                    mountOptions = [ "umask=0077" ];
                  };
                };

                root = {
                  size = "100%";
                  content = {
                    type = "btrfs";
                    extraArgs = [
                      "-f"
                      "-L"
                      "nixos"
                    ];
                    subvolumes = {
                      "@root" = subvol "/";
                      "@home" = subvol "/home";
                      "@nix" = subvol "/nix";
                      "@srv" = subvol "/srv";
                      "@docker" = subvol "/var/lib/docker";
                      "@containerd" = subvol "/var/lib/containerd";
                      "@log" = subvol "/var/log";
                    };
                  };
                };
              };
            };
          };

          fileSystems."/var/log".neededForBoot = true;
        };
      }
    )
  ];
}
