{ lib, pkgs, ... }:
{
  home.packages = lib.attrValues {
    inherit (pkgs.unstable)
      wowup-cf
      ;
  };
}
