{
  config,
  osConfig,
  inputs,
  lib,
  ...
}:
{
  imports = [
    inputs.noctalia.homeModules.default
  ];

  programs.waybar = {
    enable = lib.mkForce false;
  };
  xdg.configFile."noctalia/palettes/ascendancy.json".text = lib.toJSON {
    version = 2;
    base = "ascendancy";
    dark = {
      primary = "#${config.lib.stylix.colors.base02}";
      on_primary = "#${config.lib.stylix.colors.base0E}";
      secondary = "#${config.lib.stylix.colors.base0F}";
      on_secondary = "#${config.lib.stylix.colors.base01}";
      tertiary = "#${config.lib.stylix.colors.base01}";
      on_tertiary = "#${config.lib.stylix.colors.base0F}";
      error = "#${config.lib.stylix.colors.base08}";
      on_error = "#${config.lib.stylix.colors.base00}";
      surface = "#${config.lib.stylix.colors.base00}";
      on_surface = "#${config.lib.stylix.colors.base03}";
      surface_variant = "#${config.lib.stylix.colors.base01}";
      on_surface_variant = "#${config.lib.stylix.colors.base04}";
      outline = "#${config.lib.stylix.colors.base01}";
      shadow = "#000000";
      hover = "#${config.lib.stylix.colors.base01}";
      on_hover = "#${config.lib.stylix.colors.base0A}";
      terminal = {
        black = "#${config.lib.stylix.colors.base00}";
        red = "#${config.lib.stylix.colors.base08}";
        green = "#${config.lib.stylix.colors.base0B}";
        yellow = "#${config.lib.stylix.colors.base0A}";
        blue = "#${config.lib.stylix.colors.base0D}";
        magenta = "#${config.lib.stylix.colors.base0E}";
        cyan = "#${config.lib.stylix.colors.base0C}";
        white = "#${config.lib.stylix.colors.base05}";
        bright_black = "#${config.lib.stylix.colors.base03}";
        bright_red = "#${config.lib.stylix.colors.base08}";
        bright_green = "#${config.lib.stylix.colors.base0B}";
        bright_yellow = "#${config.lib.stylix.colors.base0A}";
        bright_blue = "#${config.lib.stylix.colors.base0D}";
        bright_magenta = "#${config.lib.stylix.colors.base0E}";
        bright_cyan = "#${config.lib.stylix.colors.base0C}";
        bright_white = "#${config.lib.stylix.colors.base07}";
      };
    };
  };
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
    settings =
      let
        baseSettings = import ./settings.nix { inherit config lib inputs; };
        hostConfigPath = lib.custom.relativeToRoot "hosts/nixos/${osConfig.hostSpec.hostName}/noctalia.nix";
        hostSettings = if lib.pathExists hostConfigPath then import hostConfigPath else { };
      in
      lib.recursiveUpdate baseSettings hostSettings
      # nixfmt hack
      |> lib.mapAttrs (n: v: lib.mkForce v);
  };
}
