{ lib, ... }:
{
  programs.btop = {
    enable = true;
    settings = {
      #NOTE: we could just have this set via stylix but after testing
      # I much prefer just forcing this theme
      color_theme = lib.mkForce "gruvbox_dark";
      round_corners = true;
      theme_background = true;
      vim_keys = true;
      disks_filter = "exclude=/ /boot /persist";
    };
  };
}
