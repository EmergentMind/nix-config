#############################################################
#
#  Gusto - Home Theatre
#  NixOS running on Intel N95 based mini PC
#
###############################################################

{
  inputs,
  lib,
  ...
}:
let
  sopsFolder = (lib.toString inputs.nix-secrets) + "/sops";
in
{
  imports = lib.flatten [
    #
    # ========== Hardware ==========
    #
    inputs.nixos-facter-modules.nixosModules.facter
    { config.facter.reportPath = ./facter.json; }

    #
    # ========== Modules ==========
    #
    (lib.custom.scanPaths ./.) # Load all host-specific *.nix files

    (map lib.custom.relativeToRoot (
      # ========== Required modules ==========
      [
        "hosts/common/core"
      ]
      ++
        # ========== Optional common modules ==========
        (map (f: "hosts/common/optional/${f}") [
          # Desktop environment and login manager
          "gnome.nix"

          # Services
          "services/openssh.nix" # allow remote SSH access

          # Network Mgmt
          "nfs-ghost-mediashare.nix" # mount the ghost mediashare

          # Misc
          "fonts.nix" # fonts
          "vlc.nix" # media player
        ])
    ))
  ];

  introdus = {
    plymouth = {
      enable = true; # boot graphics
      theme = "pixels";
    };
    services = {
      audio.enable = true;
      silent-sddm.enable = true; # desktop display manager
    };
  };

  boot.loader.systemd-boot = {
    enable = true;
    # When using plymouth, initrd can expand by a lot each time, so limit how
    # many we keep around
    configurationLimit = lib.mkDefault 5;
    consoleMode = "max";
  };
  boot.loader = {
    efi.canTouchEfiVariables = true;
    timeout = 3;
  };

  # ========== Auto-login as regular user ==========
  services.displayManager.autoLogin = {
    enable = lib.mkForce true;
    user = lib.mkForce "media";
  };
  services.displayManager.sddm.autoLogin = {
    relogin = true;
  };

  # ========== autosshTunnel ==========
  tunnels.cakes = {
    enable = true;
    sopsEntry = "keys/ssh/meek";
    sopsFile = "${sopsFolder}/shared.yaml";
    keyPath = "/etc/ssh/id_meek";
  };

  # TPM-sealed PQ age key for host sops secrets
  emergentmind.tpmSopsKey.enable = true;

  #Firmwareupdater
  #  $ fwupdmgr update
  services.fwupd.enable = true;
}
