# HACK: this is all hard-coded to ghost until KDL and nix interplay nicely or I adopt
# some sort of wrapper.... another rabbit hole
#
# Modes (all toggle back to default full-brightness / restored workspaces if any mode is active):
#   - zen   (Super+n):       switch DP-2, DP-3, HDMI-A-1 to empty workspaces
#   - game  (Super+Shift+n): blackout/dim DP-2, DP-3, HDMI-A-1 via wl-gammarelay-rs
#   - focus (Super+Alt+n):   blackout/dim DP-2, DP-3 via wl-gammarelay-rs (keep HDMI-A-1 + DP-1)
#
# NOTE: wl-gammarelay-rs must be running (started in hosts/ghost/niri/startup.kdl).
# Set DIM_BRIGHTNESS below to "0.0" for pure black or e.g. "0.05" / "0.1" for dim.

{
  pkgs,
  ...
}:
let
  toggle-monitor-mode = pkgs.writeShellApplication {
    name = "toggle-monitor-mode";
    runtimeInputs = [
      pkgs.jq
      pkgs.systemd # busctl
      pkgs.unstable.niri
      pkgs.wl-gammarelay-rs
    ];
    text = ''
      set -euo pipefail

      TARGET_MODE="''${1:-}"
      case "$TARGET_MODE" in
        zen|game|focus|off) ;;
        *)
          echo "Usage: toggle-monitor-mode <zen|game|focus|off>" >&2
          exit 2
          ;;
      esac

      PRIMARY="DP-1"
      SIDE_MONITORS=("DP-2" "DP-3")
      NON_PRIMARY=("DP-2" "DP-3" "HDMI-A-1")

      # Software brightness via wlr-gamma-control (0.0 = black, 0.05-0.1 = dimmed)
      DIM_BRIGHTNESS="0.5"
      FULL_BRIGHTNESS="1.0"

      STATE_DIR="''${XDG_RUNTIME_DIR:-/tmp}"
      STATE_FILE="''${STATE_DIR}/niri-monitor-mode"
      SAVED_WS_FILE="''${STATE_DIR}/niri-monitor-saved-ws"

      output_to_dbus_path() {
        printf '/outputs/%s' "''${1//-/_}"
      }

      gammarelay_running() {
        busctl --user status rs.wl-gammarelay >/dev/null 2>&1
      }

      set_brightness() {
        local out="$1"
        local val="$2"
        local path
        path="$(output_to_dbus_path "$out")"
        busctl --user set-property rs.wl-gammarelay "$path" rs.wl.gammarelay Brightness d "$val"
      }

      save_active_workspaces() {
        local ws_json
        ws_json="$(niri msg --json workspaces)"
        : > "$SAVED_WS_FILE"
        for out in "$@"; do
          local ws
          ws="$(jq -r --arg out "$out" '
            .[] | select(.output == $out and .is_active == true)
            | (.name // (.idx | tostring))
          ' <<< "$ws_json" | head -n 1)"
          if [[ -n "$ws" ]]; then
            printf '%s\t%s\n' "$out" "$ws" >> "$SAVED_WS_FILE"
          fi
        done
      }

      restore_all() {
        if gammarelay_running; then
          for out in "''${NON_PRIMARY[@]}"; do
            set_brightness "$out" "$FULL_BRIGHTNESS" || true
          done
        fi

        if [[ -f "$SAVED_WS_FILE" ]]; then
          while IFS=$'\t' read -r out ws; do
            [[ -z "$out" || -z "$ws" ]] && continue
            niri msg action focus-monitor "$out" >/dev/null
            niri msg action focus-workspace "$ws" >/dev/null
          done < "$SAVED_WS_FILE"
          rm -f "$SAVED_WS_FILE"
        fi

        rm -f "$STATE_FILE"
        niri msg action focus-monitor "$PRIMARY" >/dev/null
      }

      CURRENT_MODE="normal"
      if [[ -f "$STATE_FILE" ]]; then
        CURRENT_MODE="$(<"$STATE_FILE")"
      fi

      # If any mode is currently active (or "off" was requested), restore default
      if [[ "$CURRENT_MODE" != "normal" || "$TARGET_MODE" == "off" ]]; then
        restore_all
        exit 0
      fi

      case "$TARGET_MODE" in
        zen)
          save_active_workspaces "''${NON_PRIMARY[@]}"
          for out in "''${NON_PRIMARY[@]}"; do
            niri msg action focus-monitor "$out" >/dev/null
            niri msg action focus-workspace 2 >/dev/null
          done
          niri msg action focus-monitor "$PRIMARY" >/dev/null
          printf '%s\n' "zen" > "$STATE_FILE"
          ;;
        game)
          if ! gammarelay_running; then
            echo "wl-gammarelay-rs is not running (expected D-Bus service rs.wl-gammarelay)" >&2
            exit 1
          fi
          for out in "''${NON_PRIMARY[@]}"; do
            set_brightness "$out" "$DIM_BRIGHTNESS"
          done
          niri msg action focus-monitor "$PRIMARY" >/dev/null
          printf '%s\n' "game" > "$STATE_FILE"
          ;;
        focus)
          if ! gammarelay_running; then
            echo "wl-gammarelay-rs is not running (expected D-Bus service rs.wl-gammarelay)" >&2
            exit 1
          fi
          for out in "''${SIDE_MONITORS[@]}"; do
            set_brightness "$out" "$DIM_BRIGHTNESS"
          done
          printf '%s\n' "focus" > "$STATE_FILE"
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    pkgs.wl-gammarelay-rs
    toggle-monitor-mode
  ];
}
