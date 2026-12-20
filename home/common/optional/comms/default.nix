{ lib, pkgs, ... }:
{
  introdus.signal.enable = true;

  home.packages = lib.attrValues {
    # inherit (pkgs)
    #telegram-desktop
    #slack
    # ;
    inherit (pkgs.unstable)
      discord
      ;
  };
}
