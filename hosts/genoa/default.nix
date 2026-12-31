#############################################################
#
#  Genoa - Laptop
#  NixOS running on Lenovo Thinkpad E15
#
###############################################################

{
  config,
  inputs,
  lib,
  ...
}:
{
  imports = lib.flatten [
    #
    # ========== Hardware ==========
    #
    inputs.nixos-facter-modules.nixosModules.facter
    { config.facter.reportPath = ./facter.json; }

    # FIXME: Seems this is still needed for Fn keys to work?
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-e15-intel

    #
    # ========== Modules ==========
    #
    (lib.custom.scanPaths ./.) # Load all host-specific *.nix files

    (map lib.custom.relativeToRoot (
      # ========== Required modules==========
      [
        "hosts/common/core"
      ]
      ++
        # ========== Optional common modules ==========
        (map (f: "hosts/common/optional/${f}") [
          # Services
          "services/openssh.nix" # allow remote SSH access
          "services/printing.nix" # CUPS

          # Network Mgmt and
          "nfs-ghost-mediashare.nix" # mount the ghost mediashare

          # Misc
          "gaming.nix" # window manager
          "fonts.nix" # fonts
          "nvtop.nix" # GPU monitor (not available in home-manager)
          "obsidian.nix" # wiki
          "protonvpn.nix" # vpn
          "luciole.nix" # gui file manager
          "vlc.nix" # media player
          "yubikey.nix" # yubikey related packages and configs
        ])
    ))
  ];

  introdus = {
    niri.enable = true; # Wayland compositor
    plymouth = {
      enable = true; # boot graphics
      theme = "square";
    };
    services = {
      audio.enable = true;
      silent-sddm.enable = true; # desktop display manager
    };
  };

  # Battery services for noctalia
  #  batteryPowerServices.enable = true;

  boot.initrd = {
    kernelModules = [
    ];
  };

  boot.loader = {
    systemd-boot = {
      enable = true;
      # When using plymouth, initrd can expand by a lot each time, so limit how many we keep around
      configurationLimit = lib.mkDefault 5;
      consoleMode = "max";
    };
    efi.canTouchEfiVariables = true;
    timeout = 5;
  };

  services.backup = {
    enable = true;
    borgBackupStartTime = "00:10:00";

    borgServer = "${config.hostSpec.networking.subnets.grove.hosts.moth.ip}";
    borgUser = "${config.hostSpec.primaryUsername}";
    borgPort = "${lib.toString config.hostSpec.networking.ports.tcp.moth}";

    borgRemotePath = "/run/current-system/sw/bin/borg";

    borgBackupPath = "/mnt/storage/backup/${config.hostSpec.primaryUsername}";
    borgNotifyFrom = "${config.hostSpec.email.notifier}";
    borgNotifyTo = "${config.hostSpec.email.backup}";

    borgExcludes = [
      "${config.hostSpec.home}/.local/share/Steam"
    ];
  };

  # TPM-sealed PQ age key for host sops secrets
  emergentmind.tpmSopsKey.enable = true;

  #Firmwareupdater
  #  $ fwupdmgr update
  services.fwupd.enable = true;
}
