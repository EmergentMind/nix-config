{
  # osConfig,
  # lib,
  ...
}:
{
  services.kanshi = {
    # Disabled until profiles are wired to osConfig.monitors; empty settings
    # writes an empty config file that kanshi fails to parse (crash-looping).
    enable = false;
    settings = [
      # # FIXME: Come up with a way to define profiles via config.monitors?
      # {
      #   profile.name = "default";
      #   profile.outputs =
      #     osConfig.monitors
      #     |> lib.mapAttrsToList (
      #       name: value: {
      #         criteria = name;
      #         status = if value.enabled then "enable" else "disabled";
      #         mode = "${lib.toString value.width}x${lib.toString value.height}@${lib.toString value.refreshRate}Hz";
      #         scale = value.scale;
      #         adaptiveSync = value.vrr != 0;
      #         position = "${lib.toString value.x},${lib.toString value.y}";
      #       }
      #     );
      # }
    ];
  };
}
