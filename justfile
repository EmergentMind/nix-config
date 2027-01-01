# Define path to helpers

export HELPERS_PATH := justfile_directory() + "/../introdus/ta/pkgs/introdus-helpers/helpers.sh"

[private]
default:
    @just --list

# Update commonly changing flakes and prep for a build
[private]
rebuild-pre HOST=`hostname`:
    just update-nix-secrets {{ HOST }} && \
    just update {{ HOST }} nix-assets && \
    just update {{ HOST }} emergentvim && \
    just update {{ HOST }} nix-index-database && \
    just update {{ HOST }} introdus && \
    git add --intent-to-add . && \
    just update-neovim-flake

# Run post-build checks, like if sops is running properly afterwards
[private]
rebuild-post: check-sops

# Run nix flake update on neovim flake to ensure latest introdus is input
[private]
update-neovim-flake:
  cd /home/ta/dev/nix/neovim && \
  nix flake update introdus

# Run a flake check on the config
[group("checks")]
check HOST=`hostname` ARGS="":
    NIXPKGS_ALLOW_UNFREE=1 REPO_PATH=$(pwd) nix flake check \
        --impure \
        --keep-going \
        --show-trace \
        {{ ARGS }}

# Rebuild specified host
[group("building")]
rebuild HOST=`hostname`: && rebuild-post
    @just rebuild-host {{ HOST }}

# Rebuild the system and then run a flake check
[group("building")]
rebuild-full HOST=`hostname`: && rebuild-post
    @just rebuild-host {{ HOST }}
    just check {{ HOST }}

# Update all flake inputs for the specified host or the current host if none specified
[group("update")]
update HOST=`hostname` *INPUT:
    nix flake update {{ INPUT }} --timeout 5

# Update and then rebuild
[group("building")]
upgrade: update rebuild

# Generate a new age key
[group("secrets")]
age-key:
    nix-shell -p age --run "age-keygen"

# Check if sops-nix activated successfully
[group("checks")]
check-sops:
    check-sops

# Update nix-secrets flake
[group("update")]
update-nix-secrets HOST=`hostname`:
    @(cd ../nix-secrets 2>/dev/null && git fetch && git rebase > /dev/null || echo "Push your nix-secrets changes") || true
    @just update {{ HOST }} nix-secrets

# Build an iso image for installing new systems and create a symlink for qemu usage
[group("building")]
iso HOST:
    # If we dont remove this folder, libvirtd VM doesnt run with the new iso
    rm -rf result
    nix build --impure .#nixosConfigurations.iso.config.system.build.isoImage --reference-lock-file locks/{{ HOST }}.lock && ln -sf result/iso/*.iso latest_{{ HOST }}.iso

# Install the latest iso to a flash drive
[group("building")]
iso-install DRIVE HOST=`hostname`:
    just iso {{ HOST }}
    sudo dd if=$(eza --sort changed result/iso/*.iso | tail -n1) of={{ DRIVE }} bs=4M status=progress oflag=sync

# Configure a drive password using disko
# FIXME: update path — hosts/common/disks/btrfs-luks-impermanence-disko.nix no longer exists
[group("misc")]
disko DRIVE:
    #!/usr/bin/env bash
    set -euo pipefail
    umask 077
    pwfile=$(mktemp)
    trap 'rm -f "$pwfile"' EXIT
    read -rsp "LUKS password: " pw
    echo
    printf '%s' "$pw" > "$pwfile"
    unset pw
    sudo nix --experimental-features "nix-command flakes pipe-operators" run github:nix-community/disko -- \
      --mode disko \
      hosts/common/disks/btrfs-luks-impermanence-disko.nix \
      --arg disk '"{{ DRIVE }}"' \
      --arg passwordFile "\"$pwfile\""

# Run nixos-rebuild on the remote host
[group("building")]
rebuild-host HOST=`hostname`:
    @just rebuild-pre {{ HOST }}
    @rebuild-host {{ HOST }}

#
# ========== Nix-Secrets manipulation recipes ==========
#

# Update sops keys in nix-secrets repo
[group("secrets")]
sops-rekey:
    cd ../nix-secrets && for file in $(ls sops/*.yaml); do \
      sops updatekeys -y $file; \
    done

# Update all keys in sops/*.yaml files in nix-secrets to match the creation rules keys
[group("secrets")]
rekey: sops-rekey
    cd ../nix-secrets && \
      (pre-commit run --all-files || true) && \
      git add -u && (git commit -nm "chore: rekey" || true) && git push

# Update an age key anchor or add a new one
[group("secrets")]
sops-update-age-key FIELD KEYNAME KEY:
    #!/usr/bin/env bash
    source {{ HELPERS_PATH }}
    sops_update_age_key {{ FIELD }} {{ KEYNAME }} {{ KEY }}

# Update an existing user age key anchor or add a new one
[group("secrets")]
sops-update-user-age-key USER HOST KEY:
    just sops-update-age-key users {{ USER }}_{{ HOST }} {{ KEY }}

# Update an existing host age key anchor or add a new one
[group("secrets")]
sops-update-host-age-key HOST KEY:
    just sops-update-age-key hosts {{ HOST }} {{ KEY }}

# Fetch a host's TPM-sealed PQ sops age public key into nix-secrets
[group("secrets")]
tpm-sops-pubkey HOST=`hostname`:
    #!/usr/bin/env bash
    set -euo pipefail
    secrets="${NIX_SECRETS_DIR:-../nix-secrets}"
    dest="${secrets}/keys/{{ HOST }}/tpm"
    mkdir -p "${dest}"

    fetch_cmd="sudo sh -c 'for f in /persist/etc/sops/tpm/age.pub /etc/sops/tpm/age.pub; do [ -e \"\$f\" ] && cat \"\$f\" && break; done'"
    if [ "{{ HOST }}" = "$(hostname)" ]; then
      pub=$(eval "${fetch_cmd}")
    else
      pub=$(ssh "{{ HOST }}" "${fetch_cmd}")
    fi

    if [[ "${pub}" != age1pq1* ]] || [[ "${#pub}" -ne 1959 ]]; then
      echo "ERROR: Expected a 1959-char age1pq1... key from {{ HOST }}, got ${#pub} chars." >&2
      echo "Check: systemctl status sops-tpm-keygen" >&2
      exit 1
    fi

    printf '%s\n' "${pub}" >"${dest}/sops-age.pub"
    git -C "${secrets}" add "keys/{{ HOST }}/tpm/sops-age.pub"
    echo "{{ HOST }}: saved ${dest}/sops-age.pub"
    echo "Next: commit & push nix-secrets, update nix-secrets lock, and rebuild {{ HOST }} (so it unseals /run/sops-age/key)."

# Switch HOST's .sops.yaml host recipient to its TPM-sealed PQ age key and rekey
[group("secrets")]
sops-tpm-recipient HOST=`hostname`:
    #!/usr/bin/env bash
    set -euo pipefail
    source {{ HELPERS_PATH }}
    secrets="${NIX_SECRETS_DIR:-../nix-secrets}"
    export NIX_SECRETS_DIR="${secrets}" SOPS_FILE="${secrets}/.sops.yaml"

    pub="${secrets}/keys/{{ HOST }}/tpm/sops-age.pub"
    [ -s "${pub}" ] || { red "No ${pub}; run 'just tpm-sops-pubkey {{ HOST }}' first"; exit 1; }

    if [ "{{ HOST }}" = "$(hostname)" ]; then
      sudo test -s /run/sops-age/key || { red "{{ HOST }} has no unsealed key in /run/sops-age/key; rebuild it first"; exit 1; }
    else
      ssh "{{ HOST }}" sudo test -s /run/sops-age/key || { red "{{ HOST }} has no unsealed key in /run/sops-age/key; rebuild it first"; exit 1; }
    fi

    pub_val=$(tr -d '\n' <"${pub}")
    if [[ "${pub_val}" != age1pq1* ]] || [[ "${#pub_val}" -ne 1959 ]]; then
      red "ERROR: Unexpected PQ public key format or length (${#pub_val}) in ${pub}"
      exit 1
    fi

    (cd "${secrets}" && sops -d "sops/{{ HOST }}.yaml" >/dev/null) || {
      red "Can't decrypt sops/{{ HOST }}.yaml here"
      exit 1
    }

    sops_update_age_key hosts "{{ HOST }}" "${pub_val}"
    just sops-rekey

    echo
    green "Done switching {{ HOST }} host recipient to its TPM-sealed PQ key!"
    echo "Next: commit & push nix-secrets, update nix-secrets lock, rebuild {{ HOST }}, and run 'check-sops'."

# Rotate a user age key (e.g. ta_gusto, ta_ghost, ta) to a new PQ age key, update .sops.yaml, and rekey
[group("secrets")]
sops-rotate-user-age-key TARGET:
    #!/usr/bin/env bash
    set -euo pipefail
    source {{ HELPERS_PATH }}

    target="{{ TARGET }}"
    if [[ -z $(yq ".keys.users[] | select(anchor == \"${target}\")" "${SOPS_FILE}") ]]; then
      red "ERROR: No user anchor '&${target}' found in ${SOPS_FILE}"
      exit 1
    fi

    keypair=$(age-keygen -pq 2>/dev/null)
    public_key=$(echo "${keypair}" | age-keygen -y)
    secret_key=$(echo "${keypair}" | grep '^AGE-SECRET-KEY-')

    if [[ "${public_key}" != age1pq1* ]] || [[ "${#public_key}" -ne 1959 ]]; then
      red "ERROR: Unexpected PQ public key format or length (${#public_key})"
      exit 1
    fi

    if [[ "${target}" == *_* ]]; then
      host="${target#*_}"
      secret_file="${NIX_SECRETS_DIR}/sops/${host}.yaml"
      if [[ ! -f "${secret_file}" ]]; then
        red "ERROR: Host secret file not found: ${secret_file}"
        exit 1
      fi

      green "Updating keys.age in ${secret_file}"
      umask 077
      tmp_plain=$(mktemp)
      trap 'rm -f "$tmp_plain"' EXIT
      sops --config "${SOPS_FILE}" -d "${secret_file}" > "${tmp_plain}"
      NEW_AGE_KEY="${secret_key}" yq -i '.keys.age = strenv(NEW_AGE_KEY)' "${tmp_plain}"
      sops --config "${SOPS_FILE}" -e --filename-override "${secret_file}" "${tmp_plain}" > "${secret_file}.new"
      mv "${secret_file}.new" "${secret_file}"
      sops_update_age_key users "${target}" "${public_key}"
      just sops-rekey

      echo
      green "Done rotating ${target}!"
      echo "Next steps:"
      echo "  1. Commit & push nix-secrets"
      echo "  2. Update nix-secrets flake input if needed and rebuild ${host}"
      echo "     (sops-nix will extract the new key to ~/.config/sops/age/keys.txt)"
    else
      umask 077
      tmp_key=$(mktemp "${TMPDIR:-/tmp}/sops-${target}-XXXXXX.txt")
      printf '%s\n' "${keypair}" >"${tmp_key}"
      echo
      green "Generated new PQ keypair for primary user '&${target}'."
      echo "Private key saved to: ${tmp_key} (mode 0600)"
      echo "Store this key safely in your password manager / offline backup BEFORE continuing."
      read -r -p "Press Enter once backed up (or Ctrl-C to abort): " _

      sops_update_age_key users "${target}" "${public_key}"
      just sops-rekey

      echo
      green "Done rotating ${target}!"
      echo "Next steps:"
      echo "  1. Test decrypting a file with the new key: SOPS_AGE_KEY_FILE=${tmp_key} sops -d ${NIX_SECRETS_DIR}/sops/shared.yaml >/dev/null"
      echo "  2. Commit & push nix-secrets"
      echo "  3. Delete ${tmp_key} once safely backed up"
    fi

# Automatically create creation rules entries for a <host>.yaml file for host-specific secrets
[group("secrets")]
sops-add-host-creation-rules USER HOST:
    #!/usr/bin/env bash
    source {{ HELPERS_PATH }}
    sops_add_host_creation_rules "{{ USER }}" "{{ HOST }}"

# Automatically create creation rules entries for a shared.yaml file for shared secrets
[group("secrets")]
sops-add-shared-creation-rules USER HOST:
    #!/usr/bin/env bash
    source {{ HELPERS_PATH }}
    sops_add_shared_creation_rules "{{ USER }}" "{{ HOST }}"

# Automatically add the host and user keys to creation rules for shared.yaml and <host>.yaml
[group("secrets")]
sops-add-creation-rules USER HOST:
    just sops-add-host-creation-rules {{ USER }} {{ HOST }} && \
    just sops-add-shared-creation-rules {{ USER }} {{ HOST }}

#
# ========= Admin Recipes ==========
#

# Pin the current nixos generation of a host to the systemd-boot loader menu
[group("admin")]
pin HOST=`hostname`:
    #!/usr/bin/env bash
    shopt -u expand_aliases

    cmd_prefix=''
    cp_cmd='cp '
    if [ "{{ HOST }}" != "$(hostname)" ]; then
        cmd_prefix="ssh {{ HOST }}"
        cp_cmd="scp {{ HOST }}:"
    fi

    if [ ! -e "hosts/{{ HOST }}/" ]; then
        echo "ERROR: there is no {{ HOST }} host in this config"
        exit 1
    fi

    # Create a modified copy of the current systemd-boot entry and denote it as pinned
    CURRENT=$($cmd_prefix sudo nix-env --list-generations --profile /nix/var/nix/profiles/system | rg current | awk '{print $1}')
    if [[ -z $CURRENT ]]; then
        echo "ERROR: Failed to find nixos generation."
        exit 1
    fi
    PINNED=hosts/{{ HOST }}/pinned-boot-entry.conf
    ${cp_cmd}/boot/loader/entries/nixos-generation-$CURRENT.conf $PINNED
    chmod -x $PINNED
    sed -i 's/sort-key nixos/sort-key pinned/' $PINNED
    VERSION=$(grep version $PINNED | cut -f2- -d' ')
    sed -i "s/title.*/title PINNED: $VERSION/" $PINNED

    # Set the new root to prevent garbage collection
    PINNED_ROOT=/nix/var/nix/gcroots/pinned-{{ HOST }}
    $cmd_prefix sudo nix-store --add-root $PINNED_ROOT -r /nix/var/nix/profiles/system >/dev/null
    git add $PINNED
    git commit -m "chore: pin {{ HOST }} boot entry for generation $CURRENT"
    echo "Pinned generation $CURRENT to $PINNED_ROOT"
    # Rebuild in order for the newly pinned generation to populate in systemd-boot,
    echo "Rebuilding {{ HOST }} to populate boot entry..." && sleep 2
    just rebuild {{ HOST }}

# Copy all the config files to the remote host
[group("admin")]
sync USER HOST PATH:
    rsync -av --filter=':- .gitignore' -e "ssh -l {{ USER }} -oport=22" . {{ USER }}@{{ HOST }}:{{ PATH }}/nix-config

# Generate remote facter.json and add it to the repo. Mostly for migrating hosts. Use nixos-bootstrap.sh otherwise
[group("admin")]
facter HOST:
    #!/usr/bin/env bash
    if ssh {{ HOST }} "sudo /bin/sh -c 'nix run --option experimental-features \"nix-command flakes pipe-operators\" nixpkgs#nixos-facter -- -o facter.json' && sudo chmod 644 facter.json" && \
    scp {{ HOST }}:/home/$USER/facter.json hosts/{{ HOST }}/ && \
    chown $USER:$(id -g) hosts/{{ HOST }}/facter.json; then
        if ! grep facter .gitattributes | grep -q crypt; then
            echo "WARNING: You are potenttially exposing your facter.json file publicly. Add a git-crypt entry to .gitattributes"
            exit 0
        else
            echo "Added and generated hosts/{{ HOST }}/facter.json"
            git add hosts/{{ HOST }}/facter.json
        fi
    fi

# Refresh dev environment with updated inputs
[group("dev")]
dev:
    @just rebuild-pre
    direnv reload

[group("dev")]
fmt:
    nix fmt --reference-lock-file locks/$(hostname).lock

#
# ========== Noctalia recipes ==========
#

# Diff static config.toml against GUI-managed state settings.toml
[group("noctalia")]
noctalia-diff:
    @-diff -u ~/.config/noctalia/config.toml ~/.local/state/noctalia/settings.toml

# Print GUI-managed noctalia settings overrides
[group("noctalia")]
noctalia-toml:
    cat ~/.local/state/noctalia/settings.toml

# Backup the current noctalia state settings to backup folder
[group("noctalia")]
noctalia-backup:
    mkdir -p ~/.cache/noctalia/backup
    cp ~/.local/state/noctalia/settings.toml ~/.cache/noctalia/backup/settings_pre_rebuild.toml 2>/dev/null || true

# Diff current state settings against the last rebuild backup
[group("noctalia")]
noctalia-diff-last-backup:
    @-diff -u ~/.cache/noctalia/backup/settings_pre_rebuild.toml ~/.local/state/noctalia/settings.toml
