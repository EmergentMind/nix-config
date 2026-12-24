# This module supports multiple YubiKey 4 and/or 5 devices as well as a single Yubico Security Key device.
# The limitation to a single Security Key is because they do not have serial numbers and therefore the
# scripts in this module cannot uniquely identify them. See options.yubikey.identifies.description below
# for information on how to add a 'mock' serial number for a single Security key. Additional context is
# available in Issue 14 https://github.com/EmergentMind/nix-config/issues/14

{
  inputs,
  config,
  options,
  pkgs,
  lib,
  isDarwin,
  ...
}:
let
  homeDirectory = "${config.hostSpec.home}";
in
{
  options = {
    yubikey = {
      enable = lib.mkEnableOption "Enable yubikey support";
      identifiers = lib.mkOption {
        default = { };
        type = lib.types.attrsOf (lib.types.either lib.types.int lib.types.str);
        description = "Attrset of Yubikey serial numbers. NOTE: Yubico's 'Security Key' products do not use unique serial number therefore, the scripts in this module are unable to distinguish between multiple 'Security Key' devices and instead will detect a Security Key serial number as the string \"[FIDO]\". This means you can only use a single Security Key but can still mix it with YubiKey 4 and 5 devices.";
        example = lib.literalExample ''
          {
            foo = 12345678;
            bar = 87654321;
            baz = "[FIDO]";
          }
        '';
      };
      autoScreenUnlock = lib.mkOption {
        default = false;
        type = lib.types.bool;
        description = "Wake screen on yubikey insert (requires screenWakeCommand).";
      };
      screenWakeCommand = lib.mkOption {
        default = null;
        type = lib.types.nullOr lib.types.str;
        description = "Command run as the primary user (via systemd-run --user) to wake monitors when autoScreenUnlock is enabled.";
        example = lib.literalExpression ''
          "''${pkgs.niri}/bin/niri msg action power-on-monitors"
        '';
      };
      autoScreenLock = lib.mkOption {
        default = false;
        type = lib.types.bool;
        description = "Lock screen on yubikey removal";
      };
    };
  };
  config =
    let
      yubikey-up =
        let
          yubikeyIds = lib.concatStringsSep " " (
            lib.mapAttrsToList (name: id: "[${name}]=\"${lib.toString id}\"") config.yubikey.identifiers
          );
        in
        pkgs.writeShellApplication {
          name = "yubikey-up";
          runtimeInputs = lib.attrValues { inherit (pkgs) gawk systemd yubikey-manager; };
          text = ''
            #!/usr/bin/env bash
            set -euo pipefail

            serial=$(ykman list | awk '{print $NF}')
            # If it got unplugged before we ran, just don't bother
            if [ -z "$serial" ]; then
              echo "WARNING: yubikey-up ran with no YubiKey detected (unplugged before script ran)."
              exit 0
            fi

            declare -A serials=(${yubikeyIds})

            key_name=""
            for key in "''${!serials[@]}"; do
              if [[ $serial == "''${serials[$key]}" ]]; then
                key_name="$key"
              fi
            done

            if [ -z "$key_name" ]; then
              echo WARNING: Unidentified yubikey with serial "$serial" . Won\'t link an SSH key.
              exit 0
            fi

            echo "Creating links to ${homeDirectory}/id_$key_name"
            ln -sf "${homeDirectory}/.ssh/id_$key_name" ${homeDirectory}/.ssh/id_yubikey
            ln -sf "${homeDirectory}/.ssh/yubikeys/id_$key_name.pub" ${homeDirectory}/.ssh/id_yubikey.pub

            # Restart yubikey-touch-detector after USB replug (e.g., KVM/USB switch).
            # Delay briefly via a transient user timer so udev finishes binding all
            # hidraw (FIDO/U2F) interfaces before the detector rescans /dev.
            # Using a fixed unit name also debounces rapid switch toggles.
            systemd-run --machine="${config.hostSpec.primaryUsername}@.host" --user --collect --on-active=2s --timer-property=AccuracySec=100ms --unit=yubikey-touch-detector-replug systemctl --user try-restart yubikey-touch-detector.service || true
          '';
        };
      yubikey-down = pkgs.writeShellApplication {
        name = "yubikey-down";
        text = ''
          #!/usr/bin/env bash
          set -euo pipefail

          rm -f ${homeDirectory}/.ssh/id_yubikey
          rm -f ${homeDirectory}/.ssh/id_yubikey.pub
        '';
      };
    in
    lib.mkIf config.yubikey.enable (
      lib.mkMerge [
        {
          assertions = [
            {
              assertion =
                !config.yubikey.autoScreenUnlock
                || (config.yubikey.screenWakeCommand != null && config.yubikey.screenWakeCommand != "");
              message = "yubikey.screenWakeCommand must be set to a non-empty command when yubikey.autoScreenUnlock is enabled.";
            }
          ];

          environment.systemPackages = lib.flatten [
            (lib.attrValues {
              inherit (pkgs)
                gnupg
                yubikey-manager # cli-based authenticator tool. accessed via `ykman`
                pam_u2f # for yubikey with sudo
                ;
              inherit (pkgs.unstable)
                yubioath-flutter # gui-based authenticator tool. yubioath-desktop on older nixpkg channels
                ;
            })
            yubikey-up
            yubikey-down
          ];

          # Yubikey required services and config. See Dr. Duh NixOS config for reference
          services = lib.optionalAttrs (!isDarwin) {
            yubikey-agent.enable = true;

            udev.extraRules =
              lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
                # Link/unlink ssh key on yubikey add/remove
                SUBSYSTEM=="usb", ACTION=="add", ATTR{idVendor}=="1050", RUN+="${lib.getBin yubikey-up}/bin/yubikey-up"
                # NOTE: Yubikey 4 has a ID_VENDOR_ID on remove, but not Yubikey 5 BIO, whereas both have a HID_NAME.
                # Yubikey 5 HID_NAME uses "YubiKey" whereas Yubikey 4 uses "Yubikey", so matching on "Yubi" works for both
                SUBSYSTEM=="hid", ACTION=="remove", ENV{HID_NAME}=="Yubico Yubi*", RUN+="${lib.getBin yubikey-down}/bin/yubikey-down"
              ''
              + lib.optionalString config.yubikey.autoScreenLock ''
                ##
                # Yubikey 4
                ##

                # Lock the device if you remove the yubikey (use udevadm monitor -p to debug)
                SUBSYSTEM=="hid", ACTION=="remove", ENV{HID_NAME}=="Yubico Yubi*", RUN+="${pkgs.systemd}/bin/loginctl lock-sessions"
              ''
              +
                lib.optionalString (config.yubikey.autoScreenUnlock && config.yubikey.screenWakeCommand != null)
                  ''
                    SUBSYSTEM=="hid",\
                     ACTION=="add",\
                     ENV{HID_NAME}=="Yubico YubiKey FIDO",\
                     RUN+="${pkgs.systemd}/bin/systemd-run --machine=${config.hostSpec.primaryUsername}@.host --user --collect ${config.yubikey.screenWakeCommand}"
                  '';

            udev.packages = [ pkgs.yubikey-personalization ];
            pcscd.enable = true; # smartcard service
          };

          # yubikey login / sudo
          security.pam = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            u2f = {
              enable = true;
              settings = {
                cue = true; # Tells user they need to press the button
                # Central mapping file, see sops.secrets."keys/u2f" above
                authFile = config.sops.secrets."keys/u2f".path;
              };
            };
            services = {
              login.u2fAuth = true;
              sudo = {
                u2fAuth = true;
              };
            };
          };
        }
        (lib.optionalAttrs (options ? sops) {
          sops.secrets."keys/u2f" = {
            sopsFile = "${(lib.toString inputs.nix-secrets) + "/sops"}/shared.yaml";
            mode = "0444";
          };
        })
      ]
    );
}
