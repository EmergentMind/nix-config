{ lib, pkgs, ... }:
let
  scripts = {
    copy-github-subfolder = pkgs.writeShellApplication {
      name = "copy-github-subfolder";
      runtimeInputs = [ pkgs.subversion ];
      runtimeEnv = {
        LC_ALL = "C";
      };
      text = lib.readFile ./copy-github-subfolder.sh;
    };
    linktree = pkgs.writeShellApplication {
      name = "linktree";
      runtimeInputs = [ ];
      text = lib.readFile ./linktree.sh;
    };
  };
in
{
  home.packages = lib.attrValues { inherit (scripts) copy-github-subfolder linktree; };
}
