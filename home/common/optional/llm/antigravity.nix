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
      "$HOME/dev/nix/"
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
    };
  };
in
{
  programs.antigravity-cli = {
    enable = true;
    package = antigravity-cli-sandboxed;

    # settings = {
    #
    #   # default
    #   # model = "aperture-openai-compatible/GLM-5.3-Flash-EXL3";
    #   # FIXME: This should come from nix repo directly
    #   instructions = [
    #     "~/.agents/AGENTS.md"
    #   ];
    #
    #   enabled_providers = [
    #     "aperture-openai-compatible"
    #     "aperture-google-vertex"
    #   ];
    #
    #   provider = {
    #     aperture-google-vertex = {
    #       npm = "@ai-sdk/google-vertex";
    #       name = "Aperture (Vertex Gemini)";
    #       options = {
    #         baseURL = "https://TODO";
    #         apiKey = "not-required";
    #         modelsDiscovery = {
    #           enabled = true;
    #           # The plugin resolves /v1/models from the baseURL's origin.
    #           # Filter to Gemini models so non-Vertex models aren't registered under the Google publisher path.
    #           models.includeBy = [
    #             {
    #               field = "id";
    #               match = "^gemini";
    #             }
    #           ];
    #         };
    #       };
    #     };
    #
    #     aperture-openai-compatible = {
    #       npm = "@ai-sdk/openai-compatible";
    #       name = "Aperture (Completions API)";
    #       options = {
    #         baseURL = "https://TODO";
    #         apiKey = "not-required";
    #         modelsDiscovery = {
    #           enabled = true;
    #         };
    #       };
    #     };
    #   };
    #
    #   mcp.aperture = {
    #     type = "remote";
    #     url = "https://TODO";
    #   };
    #   baseURL = "http://127.0.0.1:8080/v1";
    #   # Omit apiKey if your agent-sandbox proxy injects credentials or you use /connect
    #   modelsDiscovery = {
    #     enabled = true;
    #     smartModelName = true;
    #     # Only needed if your engine exposes /models instead of /v1/models:
    #     # endpoint = "/models";
    #   };
    #   plugin = [ "file://${pkgs.antigravity-cli-models-discovery}/dist" ];
    # };
  };
}
