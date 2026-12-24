{ inputs, ... }:
{
  imports = [
    inputs.luciole.nixosModules.default
  ];

  programs.luciole = {
    enable = true;
  };

  services = {
    gvfs.enable = true; # Trash, thumbnails, and remote locations (SFTP, SMB, WebDAV)
    udisks2.enable = true; # storage device manipulation
  };
}
