# home level sops. see hosts/common/optional/sops.nix for hosts level
{
  inputs,
  config,
  osConfig,
  lib,
  ...
}:
let
  sopsFolder = (lib.toString inputs.nix-secrets) + "/sops";
  homeDirectory = config.home.homeDirectory;
  # FIXME(yubikey): move this and other yubi stuff to be set as yubikey module options
  # so it doesn't interfere with bootstrapping
  yubikeys = [
    "maya"
    "mara"
    "manu"
    "macy"
  ];
  yubikeySecrets = lib.optionalAttrs osConfig.hostSpec.useYubikey (
    lib.attrsets.mergeAttrsList (
      lib.lists.map (name: {
        "keys/ssh/${name}" = {
          sopsFile = "${sopsFolder}/shared.yaml";
          path = "${homeDirectory}/.ssh/id_${name}";
        };
      }) yubikeys
    )
  );
in
{
  imports = [ inputs.sops-nix.homeManagerModules.sops ];
  sops = {
    # This is the location of the host specific age-key for ta and will to have been extracted to this location via hosts/common/core/sops.nix on the host
    age.keyFile = "${homeDirectory}/.config/sops/age/keys.txt";

    defaultSopsFile = "${sopsFolder}/${osConfig.hostSpec.hostName}.yaml";
    validateSopsFiles = false;

    secrets = {
      # formatted as extra-access-tokens = github.com=<PAT token>
      "tokens/nix-access-tokens" = {
        sopsFile = "${sopsFolder}/shared.yaml";
      };
    }
    // lib.optionalAttrs osConfig.hostSpec.isDevelopment (
      # LLM tokens, use agents.yaml since it's shared with modules/hosts/nixos/microvms/agents.nix
      [
        "openai"
        "anthropic"
        "google"
        "deepseek"
      ]
      |> map (name: {
        "tokens/${name}" = {
          sopsFile = "${sopsFolder}/agents.yaml";
        };
      })
      |> lib.mergeAttrsList
    )
    // yubikeySecrets;
  };
}
