{ pkgs, lib, ... }:
{
  home.packages = lib.flatten [
    (lib.attrValues {
      inherit (pkgs)
        ffmpeg
        spotify
        vlc
        ;
    })
  ];
}
