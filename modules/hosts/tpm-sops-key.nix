# The host's sops age key, sealed by its TPM.
#
# A oneshot (sops-tpm-keygen) creates a post-quantum age key once, seals it
# with systemd-creds to this TPM (no PCRs, so firmware and Secure Boot changes
# don't break it) in <keyDir>/age.cred, and writes the recipient to
# <keyDir>/age.pub. Activation unseals it to /run/sops-age/key before sops-nix
# installs secrets. The plain key is never written to disk.
#
# sops-nix only switches to the key once its recipient is in nix-secrets
# (keys/<host>/tpm/sops-age.pub, fetched by `just tpm-sops-pubkey <host>`);
# until then the ssh host key keeps working.
{
  config,
  lib,
  pkgs,
  namespace,
  ...
}:
let
  cfg = config.${namespace}.tpmSopsKey;
  hostName = config.networking.hostName;
  cred = "${cfg.keyDir}/age.cred";
  runKey = "/run/sops-age/key";
  recipient = lib.custom.tpmPublicKey hostName "sops-age";
  systemdCreds = "${config.systemd.package}/bin/systemd-creds";

  keygen = pkgs.writeShellApplication {
    name = "sops-tpm-keygen";
    runtimeInputs = [
      pkgs.age
      pkgs.coreutils
      pkgs.util-linux
    ];
    text = ''
      dir=${lib.escapeShellArg cfg.keyDir}
      if [ -e "$dir/age.cred" ]; then
        exit 0
      fi
      umask 077
      install -d -m 0700 "$dir"
      key=$(age-keygen -pq 2>/dev/null)
      pub=$(age-keygen -y <<<"$key")
      ${systemdCreds} encrypt --with-key=tpm2 --tpm2-pcrs= --name=sops-age - "$dir/age.cred.new" <<<"$key"
      unset key
      # Only keep a credential that this TPM can open again
      if [ "$(${systemdCreds} decrypt --name=sops-age "$dir/age.cred.new" - | age-keygen -y)" != "$pub" ]; then
        rm -f "$dir/age.cred.new"
        echo "sealed key does not round-trip, not keeping it" >&2
        exit 1
      fi
      mv "$dir/age.cred.new" "$dir/age.cred"
      echo "$pub" >"$dir/age.pub"
      chmod 0644 "$dir/age.pub"
      logger -t sops-tpm-key "created sops age key: $pub"
    '';
  };
in
{
  options.${namespace}.tpmSopsKey = {
    enable = lib.mkEnableOption "a TPM-sealed age key for the host's sops secrets";
    keyDir = lib.mkOption {
      type = lib.types.str;
      default = "${config.hostSpec.persistFolder}/etc/sops/tpm";
      description = "Where the sealed key and its recipient live. Must be mounted before activation.";
    };
  };

  config = lib.mkIf cfg.enable {
    security.tpm2.enable = true;

    systemd.services.sops-tpm-keygen = {
      description = "Create the TPM-sealed sops age key if missing";
      wantedBy = [ "multi-user.target" ];
      after = [
        "local-fs.target"
        "tpm2.target"
      ];
      unitConfig.ConditionPathExists = "/dev/tpmrm0";
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = lib.getExe keygen;
      };
    };

    system.activationScripts = lib.mkIf (recipient != null) {
      sopsTpmKey = {
        deps = [ "specialfs" ];
        text = ''
          mkdir -p -m 0700 ${dirOf runKey}
          # On failure leave an empty key file, so the ssh host key still works
          if ! ${systemdCreds} decrypt --name=sops-age ${cred} ${runKey}; then
            echo "sops-tpm-key: could not unseal ${cred}" >&2
            : >${runKey}
          fi
        '';
      };
      setupSecretsForUsers.deps = [ "sopsTpmKey" ];
      setupSecrets.deps = [ "sopsTpmKey" ];
    };

    # The ssh host key stays listed, so files not yet rekeyed still decrypt
    sops.age.keyFile = lib.mkIf (recipient != null) runKey;
  };
}
