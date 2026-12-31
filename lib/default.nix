# migrated to introdus
{ lib, secrets, ... }:
{
  # use path relative to the root of this project
  relativeToRoot = lib.path.append ../.;

  # Public half of a TPM-sealed key, fetched with `just tpm-sops-pubkey <host>`
  # into nix-secrets keys/<host>/tpm/<name>.pub. null until fetched, so callers
  # fall back to the existing key during the two-step switch-over.
  tpmPublicKey =
    host: name:
    let
      file = "${lib.toString secrets}/keys/${host}/tpm/${name}.pub";
    in
    if lib.pathExists file then lib.trim (lib.readFile file) else null;
}
