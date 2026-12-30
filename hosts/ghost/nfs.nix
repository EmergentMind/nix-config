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
        /mnt/media1/mediashare ${genoaIP}/24(${options}) ${gustoIP}/24(${options}) ${grovrIP}/24(${options} ${genoaGladeIP}/24(${options}) ${grovrGladeIP}/24(${options})
      '';
  };
}
