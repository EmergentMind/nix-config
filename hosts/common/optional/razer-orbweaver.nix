{ config, pkgs, ... }:
{
  hardware.openrazer = {
    enable = true;
    users = [ config.hostSpec.primaryUsername ];
  };
  environment.systemPackages = [
    pkgs.polychromatic
  ];
}
