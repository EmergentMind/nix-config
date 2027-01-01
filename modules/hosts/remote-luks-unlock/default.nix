{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.remoteLuksUnlock;
in
{
  options = {
    services.remoteLuksUnlock = {
      enable = lib.mkEnableOption "Boot-time remote LUKS decrypt unlock service";
      unlockOnly = lib.mkOption {
        type = lib.types.bool;
        default = true;
        example = false;
        description = "Only allow unlocking of the root filesystem as opposed to general SSH access";
      };
      ssh = lib.mkOption {
        type = lib.types.submodule {
          options = {
            port = lib.mkOption {
              type = lib.types.int;
              default = config.hostSpec.networking.ports.tcp.ssh;
              example = 22;
              description = "Port to listen for incoming SSH connections for remote LUKS unlock";
            };
            users = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ config.hostSpec.primaryUsername ];
              example = [
                "alice"
                "bob"
              ];
              #checks = ({ value, ... }: lib.all (n: config.users.users ? n) value);
              description = "List of users whose authorized keys will be allowed to LUKs unlock this host";
            };
            key = lib.mkOption rec {
              type = lib.types.path;
              default = lib.custom.relativeToRoot "hosts/${config.hostSpec.hostName}/initrd_ed25519_key";
              example = default;
              description = ''
                sshd private key as generated with `ssh-keygen -t ed25519 -f initrd_ed25519_key` or similar.\n
                NOTE: This file should be encrypted with git-crypt or similar. See .gitattributes for example'';
            };
          };
        };
        default = { };
      };
      notify = lib.mkOption {
        type = lib.types.submodule {
          options = {
            enable = lib.mkOption {
              type = lib.types.bool;
              default = true;
              example = true;
              description = "Whether or not to configure email notification on boot to indicate SSH-based LUKs unlock is read";
            };
            to = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ config.hostSpec.email.admin ];
              example = [ "admin@example.com" ];
              description = "List of emails to send unlock notifications to";
            };
            from = lib.mkOption {
              type = lib.types.str;
              default = config.hostSpec.email.luksUnlock;
              example = "notifications@example.com";
              description = "Email address to send unlock notifications from";
            };
            server = lib.mkOption {
              type = lib.types.str;
              default = config.hostSpec.email.externalServer;
              example = "smtp.protonmail.ch";
              description = "Notification SMTP server";
            };
            port = lib.mkOption {
              type = lib.types.int;
              default = lib.toInt config.hostSpec.email.externalPort;
              example = 587;
              description = "Port of notification SMTP Server";
            };
            user = lib.mkOption {
              type = lib.types.str;
              default = config.hostSpec.email.luksUnlock;
              example = "notifications@example.com";
              description = "SMTP username for authentication";
            };
            passwordSopsKey = lib.mkOption {
              type = lib.types.str;
              default = "passwords/email/luks_unlock";
              example = "passwords/email/luks_unlock";
              description = ''
                SOPS secret key containing the SMTP password for authentication (read from
                `nix-secrets/sops/shared.yaml` and rendered into `/etc/msmtprc` via `sops.templates`
                so the password is never copied to `/nix/store`).
              '';
            };
          };
        };
        default = { };
      };
    };
  };

  config = lib.mkIf config.services.remoteLuksUnlock.enable {
    boot.initrd =
      let
        recipients = lib.concatStringsSep ", " cfg.notify.to;
        host = config.networking.hostName;
        luksReadyScript = pkgs.writeShellScript "luks-ready-notify" ''
          ${pkgs.msmtp}/bin/msmtp -C /etc/msmtprc --logfile /dev/null -t <<EOF
          Subject: [${host}: boot] LUKS Unlock Ready
          To: ${recipients}

          ${host} is booted and ssh for LUKS unlock is ready
          EOF
        '';
      in
      {
        luks.forceLuksSupportInInitrd = true;
        # Runtime files from sops, appended to the initrd at bootloader install
        # so the SMTP password is never exposed in `/nix/store`
        secrets = lib.optionalAttrs (cfg.notify.enable && !config.hostSpec.isMinimal) {
          "/etc/msmtprc" = config.sops.templates."initrd-msmtprc".path;
        };
        network = {
          enable = true;
          ssh = {
            enable = true;
            port = cfg.ssh.port;
            authorizedKeys =
              cfg.ssh.users
              |> map (user: config.users.users.${user}.openssh.authorizedKeys.keys)
              |> lib.concatLists;
            hostKeys = [ cfg.ssh.key ];
            extraConfig = ''
              PrintMotd yes
            '';
          };
        };

        systemd = {
          enable = true;
          emergencyAccess = cfg.unlockOnly;
          contents = {
            "/etc/motd".text = ''
              Use systemd-tty-ask-password-agent
            '';
          }
          // lib.optionalAttrs cfg.notify.enable {
            # Available so msmtp can switch from `tls_certcheck off` to `tls_trust_file`
            "/etc/ssl/certs/ca-certificates.crt".source = "${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt";
          };
          users.root.shell = if cfg.unlockOnly then "/bin/systemd-tty-ask-password-agent" else "/bin/bash";

          extraBin =
            lib.optionalAttrs (!cfg.unlockOnly) {
              ip = lib.getExe' pkgs.iproute2 "ip";
              ping = lib.getExe' pkgs.iputils "ping";
            }
            // lib.optionalAttrs cfg.notify.enable {
              msmtp = lib.getExe' pkgs.msmtp "msmtp";
              luks-ready-notify = luksReadyScript;
            };

          # Configure system to auto-reboot instead of hang on emergency
          # this allows retrying if passphrase was pasted incorrectly
          targets.emergency.wants = [
            "initrd-reboot.timer"
          ];

          timers = {
            initrd-reboot = {
              unitConfig.DefaultDependencies = false;
              timerConfig = {
                OnActiveSec = "10";
                Unit = "initrd-reboot.service";
              };
              conflicts = [ "shutdown.target" ];
              before = [
                "timers.target"
                "shutdown.target"
              ];
            };
          };

          services = {
            initrd-reboot = {
              description = "Reboot device to avoid hang on emergency access";
              unitConfig.DefaultDependencies = false;
              serviceConfig = {
                Type = "oneshot";
                ExecStart = "systemctl reboot";
              };
            };
          }
          // lib.optionalAttrs cfg.notify.enable {
            luks-ready-notify = {
              description = "Email notification when LUKS unlock via SSH is ready";
              unitConfig.DefaultDependencies = false;
              after = [
                "network-online.target"
                "initrd-nixos-copy-secrets.service"
              ];
              before = [
                "sshd.service"
              ];
              wants = [
                "network-online.target"
                "initrd-nixos-copy-secrets.service"
              ];
              wantedBy = [ "sshd.service" ];

              serviceConfig = {
                Type = "oneshot";
                ExecStart = "${luksReadyScript}";
                StandardOutput = "journal";
                StandardError = "journal";
              };
            };
          };
        };
      };
    sops = lib.mkIf (cfg.notify.enable && !config.hostSpec.isMinimal) {
      secrets.${cfg.notify.passwordSopsKey}.sopsFile =
        "${lib.toString inputs.nix-secrets}/sops/shared.yaml";
      templates."initrd-msmtprc".content = ''
        defaults
        syslog on

        account default
        auth on
        from ${cfg.notify.from}
        host ${cfg.notify.server}
        password ${config.sops.placeholder.${cfg.notify.passwordSopsKey}}
        port ${lib.toString cfg.notify.port}
        syslog LOG_MAIL
        tls on
        tls_starttls on
        # TODO: replace with tls_trust_file /etc/ssl/certs/ca-certificates.crt once local SMTP server has a trusted cert
        tls_certcheck off
        user ${cfg.notify.user}
      '';
    };
    assertions = [
      {
        # Use toString instead of string interpolation so Nix checks the path
        # without trying to copy a missing file into the store first.
        assertion = lib.pathExists (toString config.services.remoteLuksUnlock.ssh.key);
        message = ''
          You must generate an ssh key:
            ssh-keygen -t ed25519 -f ${toString config.services.remoteLuksUnlock.ssh.key}
        '';
      }
    ];
  };
}
