{
  pkgs,
  inputs,
  config,
  lib,
  isDarwin,
  ...
}:
let
  platform = if isDarwin then "darwin" else "nixos";
  platformModules = "${platform}Modules";
in
{
  imports = [
    inputs.stylix.${platformModules}.stylix
  ];

  # Also see modules/home/auto-styling.nix
  config = lib.mkIf config.hostSpec.isAutoStyled {
    stylix = {
      enable = true;

      # Don't complain about version mismatch, since stylix updates slower than nixpkgs
      enableReleaseChecks = false;

      autoEnable = true;
      polarity = "dark";
      image = config.hostSpec.wallpaper;
      base16Scheme = "${pkgs.base16-schemes}/share/themes/${config.hostSpec.theme}.yaml";

      opacity = {
        applications = 1.0;
        terminal = 1.0;
        desktop = 1.0;
        popups = 0.8;
      };

      cursor = lib.mkForce {
        name = "Ascendancy";
        size = 40;
        package = pkgs.ascendancy-cursors;
      };

      # FIXME: This needs to be synchronized with fonts.nix
      fonts = rec {
        monospace = {
          name = "FiraMono Nerd Font";
          package = pkgs.nerd-fonts.fira-mono;
        };
        sansSerif = monospace;
        serif = monospace;
        emoji = {
          package = pkgs.nerd-fonts.symbols-only;
          name = "Nerd Fonts Symbols Only";
        };
        sizes = {
          #FiraCode/FiraMono is great but hard to read at 12 on 4k
          terminal = 14;
          desktop = 14;
          popups = 12;
        };
      };
      # program specific exclusions
      #targets.foo = {
      #  enable = true;
      #  property = bar;
      #};
    };
  };
}
