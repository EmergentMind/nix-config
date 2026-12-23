{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.hostSpec) isAutoStyled;
in
{
  fonts = {
    # WARNING: Disabling enableDefaultPackages will mess up fonts on sites like
    # https://without.boats/blog/pinned-places/ with huge gaps after the ' character
    enableDefaultPackages = true;

    fontDir.enable = true;
    packages =
      (lib.attrValues {
        inherit (pkgs)
          noto-fonts
          source-sans
          source-serif

          # icon fonts
          material-design-icons
          font-awesome

          # for work
          montserrat
          vista-fonts
          ;
        inherit (pkgs.unstable.nerd-fonts)
          jetbrains-mono
          ;
      })
      ++ lib.optionals (!isAutoStyled) (
        lib.attrValues {
          inherit (pkgs.unstable.nerd-fonts)
            fira-mono
            iosevka
            symbols-only
            ;
        }
      );
    fontconfig.defaultFonts =
      if isAutoStyled then
        {
          # serif, sansSerif, and emoji are set by stylix.fonts in auto-styling.nix
          monospace = lib.unique [
            config.stylix.fonts.monospace.name
            "JetBrainsMono Nerd Font"
            config.stylix.fonts.serif.name
          ];
        }
      else
        {
          serif = [ "Iosevka Nerd Font Mono" ];
          sansSerif = [ "FiraMono Nerd Font Mono" ];
          monospace = [
            "FiraMono Nerd Font Mono"
            "JetBrainsMono Nerd Font"
            "Iosevka Nerd Font Mono"
          ];
          emoji = [ "Nerd Fonts Symbols Only" ];
        };
  };
}
