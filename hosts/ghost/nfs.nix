{ config, ... }:
{
  networking.firewall.allowedTCPPorts = [ 2049 ];

  services.nfs.server = {
    enable = true;
    exports =
      let
        genoaIP = config.hostSpec.networking.subnets.grove.hosts.genoa.ip;
        gustoIP = config.hostSpec.networking.subnets.grove.hosts.gusto.ip;
        grovrIP = config.hostSpec.networking.subnets.grove.hosts.grovr.ip;
        genoaGladeIP = config.hostSpec.networking.subnets.glade.hosts.genoa.ip;
        grovrGladeIP = config.hostSpec.networking.subnets.glade.hosts.grovr.ip;
        options = "rw,sync,no_subtree_check";
      in
      ''
        /mnt/media1/mediashare ${genoaIP}/32(${options}) ${gustoIP}/32(${options}) ${grovrIP}/32(${options}) ${genoaGladeIP}/32(${options}) ${grovrGladeIP}/32(${options})
      '';
  };
}
