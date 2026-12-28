_:
let
  extraDisk1 = "extra";
in
{
  system.disks = {
    primary = "/dev/sda";
    bootSize = "1G";
    swapSize = "16G";
    luks.enable = false;
    extraDisks = [
      {
        # 1TB /dev/sdb
        name = extraDisk1;
        path = "/dev/disk/by-id/ata-WDC_WDS500G2B0A-00SM50_201723800798-part1";
      }
    ];
  };
  #NOTE: The fstab entries are defined for extraDisks here instead of within the
  # disko part of nix-config/modules/hosts/disks.nix so that they aren't
  # formatted and partitioned by disko.
  fileSystems."/mnt/extra" = {
    device = "/dev/mapper/${extraDisk1}";
    fsType = "btrfs";
    options = [
      "subvol=@extra"
      "compress=zstd"
      "nofail"
      "noauto"
      "x-systemd.automount"
      "x-systemd.device-timeout=10s"
    ];
  };
}
