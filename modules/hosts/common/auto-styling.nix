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
      base16Scheme =
        if config.hostSpec.theme == "seafoam-pastel" then
          {
            scheme = "Seafoam Pastel";
            author = "EmergentMind (inline palette)";
            base00 = "243435";
            base01 = "2d4142";
            base02 = "3a5354";
            base03 = "6a8586";
            base04 = "9ab5b6";
            base05 = "d4e7d4";
            base06 = "e0eeee";
            base07 = "f0f7f7";
            base08 = "cf937a";
            base09 = "faa0a0";
            base0A = "fae79d";
            base0B = "a8d8b9";
            base0C = "8ac6c4";
            base0D = "8eb8e5";
            base0E = "c6a8d8";
            base0F = "98d9c2";
          }
        else
          "${pkgs.base16-schemes}/share/themes/${config.hostSpec.theme}.yaml";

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

      # Primary fonts (single source of truth; fonts.nix derives fallbacks from stylix.fonts)
      fonts = rec {
        monospace = {
          name = "FiraMono Nerd Font Mono";
          package = pkgs.unstable.nerd-fonts.fira-mono;
        };
        sansSerif = monospace;
        serif = {
          name = "Iosevka Nerd Font Mono";
          package = pkgs.unstable.nerd-fonts.iosevka;
        };
        emoji = {
          package = pkgs.unstable.nerd-fonts.symbols-only;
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
