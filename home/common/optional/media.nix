{ pkgs, lib, ... }:
let
  videoPlayers = if pkgs.stdenv.hostPlatform.isDarwin then [ pkgs.mpv ] else [ pkgs.vlc ];
in
{
  home.packages = lib.flatten [
    (lib.attrValues {
      inherit (pkgs)
        ffmpeg
        spotify
        ;
    })

    videoPlayers
  ];
}
