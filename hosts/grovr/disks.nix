_:
let
  extraDisk1 = "extra";
in
{
  system.disks = {
    # 128GB /dev/sda (Kingston SSD)
    primary = "/dev/disk/by-id/ata-KINGSTON_RBUSNS8180S3128GI_50026B7E73A0C90A";
    bootSize = "1G";
    swapSize = "16G";
    luks.enable = false;
    extraDisks = [
      {
        # 1TB /dev/sdb (WD HDD)
        name = extraDisk1;
        path = "/dev/disk/by-id/ata-WDC_WD10SPZX-21Z10T0_WD-WXE1A67E6H69";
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
