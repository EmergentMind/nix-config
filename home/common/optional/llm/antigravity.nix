{ pkgs, inputs, ... }:
let
  mkSandbox = inputs.agent-sandbox.lib.${pkgs.system}.mkSandbox;
  commonTools = inputs.agent-sandbox.lib.${pkgs.system}.commonTools;
  antigravity-cli-sandboxed = mkSandbox {
    pkg = pkgs.unstable.antigravity-cli;
    binName = "agy";
    # NOTE: use outName to differentiate between the actual binary name and the name you want to use
    # when invoking the sandboxed version. This only needs to be different if you have the pkg
    # installed in the host as well
    outName = "agy";
    allowedPackages = commonTools ++ [
      # pkgs.ipmitool
      # pkgs.freeipmi
      # pkgs.openssh
      # pkgs.tcpdump
      # pkgs.python313
      # pkgs.qemu
    ];
    # This is for OpenBMC only
    allowedHostPorts = [
      2223 # ssh for qemu image
      2222 # ssh for qemu image
      2623 # ipmi for qemu image
    ];
    # Uncomment to always work in one directory, wherever you launch from:
    # workspaceDir = "$HOME/projects/my-project";
    roDirs = [
      # "$HOME/ta"
    ];
    rwDirs = [
      "$HOME/.config/antigravity"
      "$HOME/.gemini/"
      "$HOME/.agents/"
      "$HOME/.cache/antigravity"
      # nix repos
      "$HOME/dev/nix/"
      "$HOME/dev/abbot-wiki/"
      "$HOME/dev/ascendancy-scheme/"
      "$HOME/dev/ascendancy-cursors/"
      "$HOME/pub/nix/fidgetingbits/nix-config"
      "$HOME/pub/nix/fidgetingbits/nix-assets"
      "$HOME/pub/nix/fidgetingbits/neovim"
    ];
    rwFiles = [ ];
    # For git identity, uncomment to bind your host gitconfig (see README):
    # roFiles = [ "$HOME/.config/git/config" ];
    env = {
    };
    allowedDomains = {
      # Core Antigravity backend & Remote Control
      "antigravity.google" = "*";

      # Agent APIs, Cloud Code endpoints (cloudcode-pa), & OAuth token exchange
      "googleapis.com" = "*";

      # Google Account OAuth (accounts.google.com) & antigravity.google.com
      "google.com" = "*";

      # Supporting assets / user profile / auth metadata
      "gstatic.com" = "*";
      "googleusercontent.com" = "*";

      # Nix resources
      "nixos.org" = "*";
      "noogle.dev" = "*";
      "nix.dev" = "*";
      "github.com/nix-community" = "*";
      "nix-community.github.io" = "*";

      # Config resources
      "noctalia.dev" = "*";
      "github.com/noctalia-dev" = "*";
      "niri.org" = "*";
      "github.com/niri-wm" = "*";
      "neovim.io" = "*";
      "github.com/neovim" = "*";
      "neovide.dev" = "*";
      "github.com/neovide" = "*";
    };
  };
in
{
  programs.antigravity-cli = {
    enable = true;
    package = antigravity-cli-sandboxed;
  };
}
