{
  inputs,
  lib,
  ...
}:
{
  accessibility = {
    ui_scale = 1.0;
  };
  audio = { };
  backdrop = {
    blur_intensity = 0.5;
    enabled = false;
    tint_intensity = 0.3;
  };
  bar = {
    order = [ "widgets" ];
    widgets = {
      auto_hide = false;
      auto_hide_delay_ms = 0;
      background_opacity = lib.mkForce 1.0;
      border = "outline_variant";
      border_width = 0.0;
      capsule = false;
      compositor_blur = true;
      concave_edge_corners = true;
      font_scale = 1.25;
      font_weight = 500;
      hover_highlight = true;
      layer = "top";
      margin_edge = 4;
      margin_ends = 4;
      padding = 14;
      panel_overlap = 1;
      position = "top";
      radius = 12;
      reserve_space = true;
      scale = 1.0;
      shadow = true;
      show_on_workspace_switch = true;
      show_tooltip = true;
      smart_auto_hide = false;
      thickness = 34;
      widget_spacing = 6;
      start = [
        "spacer"
        "workspaces"
      ];
      center = [
        "active_window"
        "spacer"
        "bar"
      ];
      end = [
        "media"
        "spacer"
        "volume"
        "yubikey-sound"
        "spacer"
        "tray"
        "notifications"
        "clipboard"
        "spacer"
        "bluetooth"
        "network"
        "brightness"
        "battery"
        "spacer"
        "date"
        "spacer"
      ];
    };
  };
  battery = {
    warning_threshold = 20;
  };
  brightness = {
    enable_ddcutil = false;
    minimum_brightness = 0.2;
    sync_all_monitors = false;
  };
  calendar = {
    enabled = true;
    event_date_format = "%A %e %B";
  };
  control_center = {
    shortcuts = [
      { type = "wifi"; }
      { type = "bluetooth"; }
    ];
  };
  desktop_widgets = {
    enabled = false;
  };
  dock = {
    active_monitor_only = true;
    auto_hide = true;
    enabled = false;
    inactive_opacity = 0.6;
    launcher_icon = "";
    launcher_position = "end";
    pinned = [ ];
    position = "bottom";
  };
  hooks = {
    colors_changed = [ ];
    session_locked = [ ];
    session_unlocked = [ ];
    started = [ ];
    theme_mode_changed = [ ];
    wallpaper_changed = [ ];
  };
  idle = {
    behavior_order = [
      "lock"
      "screen-off"
    ];
    behavior = {
      lock = {
        timeout = 660;
        action = "lock";
        enabled = false;
      };
      screen-off = {
        timeout = 600;
        action = "screen_off";
        enabled = false;
      };
      suspend = {
        timeout = 1800;
        action = "lock_and_suspend";
        enabled = false;
      };
    };
  };
  keybinds = {
    cancel = [
      "Escape"
    ];
    copy = [
      "Ctrl+c"
    ];
    delete = [
      "Delete"
    ];
    down = [
      "Down"
      "Ctrl+j"
    ];
    left = [
      "Left"
      "Ctrl+h"
    ];
    right = [
      "Right"
      "Ctrl+l"
    ];
    save = [
      "Ctrl+s"
    ];
    tab_next = [
      "Tab"
    ];
    tab_previous = [
      "Shift+ISO_Left_Tab"
    ];
    up = [
      "Up"
      "Ctrl+k"
    ];
    validate = [
      "Return"
      "KP_Enter"
      "space"
    ];
  };
  location = {
    auto_locate = false;
    address = "Calgary Canada";
  };
  lockscreen = {
    allow_empty_password = true;
    blur_intensity = 0.25;
    enabled = true;
    fingerprint = true;
    lock_before_suspend = true;
    monitors = [ ];
    tint_intensity = 0.6;
    transition = [
      "crt"
      "honeycomb"
      "pixel"
    ];
  };
  nightlight = {
    enabled = false;
  };
  notification = {
    background_opacity = 0.97;
    border = true;
    border_color = "outline_variant";
    border_width = 1.0;
    collapse_on_dismiss = true;
    enable_daemon = true;
    filter_order = [
      "chrome"
      "chromium"
      "discord"
      "firefox"
      "yubikey"
    ];
    follow_focused_output = false;
    history_retention_hours = 0;
    keep_dismissed_in_history = true;
    layer = "top";
    max_visible = 0;
    monitors = [ ];
    offset_x = 20;
    offset_y = 8;
    position = "top_right";
    scale = 1.0;
    show_actions = true;
    show_app_name = true;
    width = 360;
    filter =
      (lib.genAttrs [ "chrome" "chromium" "discord" "firefox" ] (app: {
        allow_permanent = false;
        allowed_urgencies = [ "critical" ];
        bypass_dnd = false;
        enabled = true;
        match = app;
        match_content = "";
        play_sound = false;
        save_history = true;
        show_toast = true;
      }))
      // {
        yubikey = {
          allow_permanent = false;
          allowed_urgencies = [
            "low"
            "normal"
            "critical"
          ];
          bypass_dnd = false;
          enabled = true;
          match = "yubikey";
          match_content = "";
          play_sound = false;
          save_history = true;
          show_toast = true;
        };
      };
  };
  osd = {
    background_opacity = 0.97;
    border = true;
    border_color = "outline_variant";
    border_width = 1.0;
    enabled = true;
    follow_focused_output = false;
    hide_delay_ms = 1400;
    monitors = [ ];
    offset_x = 20;
    offset_y = 8;
    orientation = "horizontal";
    position = "top_right";
    scale = 1.0;
  };
  plugins = {
    auto_update = "all";
    enabled = [
      "noctalia/timer"
      "introdus/yubikey-sound-notification"
    ];
    source = [
      {
        enabled = true;
        kind = "git";
        location = "https://github.com/noctalia-dev/official-plugins";
        name = "official";
      }
      {
        enabled = true;
        kind = "git";
        location = "https://github.com/noctalia-dev/community-plugins";
        name = "community";
      }
      {
        enabled = true;
        kind = "path";
        location = "${inputs.introdus}/extras/noctalia/plugins";
        name = "introdus";
      }
    ];
  };
  plugin_settings = {
    "noctalia/timer" = {
      panel_position = "center_left";
    };
  };
  shell = {
    avatar_path = "/home/ta/dev/nix/nix-assets/images/avatars/emergentmind_avatar_200k.png";
    corner_radius_scale = 1.0;
    font_family = "FiraMono Nerd Font Mono";
    telemetry_enabled = false;
    time_format = "{:%H:%M}";
    animation = {
      enabled = true;
      speed = 1.0;
    };
    launcher = {
      app_grid = false;
      categories = true;
      default_view = "recent";
      layout = "full";
      search_position = "bottom";
      show_session_button = false;
      show_settings_button = false;
      track_usage = true;
    };
    panel = {
      shadow = true;
    };
    screen_corners = {
      enabled = false;
    };
    session = {
      grid = false;
      grid_columns = 3;
      show_shortcuts = true;
      actions = [
        {
          action = "lock";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "1";
          variant = "default";
        }
        {
          action = "lock_and_suspend";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "2";
          variant = "default";
        }
        {
          action = "hibernate";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "3";
          variant = "default";
        }
        {
          action = "reboot";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "4";
          variant = "default";
        }
        {
          action = "logout";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "5";
          variant = "default";
        }
        {
          action = "shutdown";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "6";
          variant = "destructive";
        }
        {
          action = "reboot_to_uefi";
          command = "";
          countdown_seconds = 0.0;
          enabled = true;
          glyph = "";
          label = "";
          shortcut = "7";
          variant = "default";
        }
      ];
    };
    shadow = {
      direction = "down";
    };
  };
  system = {
    monitor = {
      cpu_temp_activity_threshold = 80.0;
      cpu_temp_critical_threshold = 90.0;
      cpu_usage_activity_threshold = 80.0;
      cpu_usage_critical_threshold = 90.0;
      disk_free_pct_activity_threshold = 20.0;
      disk_free_pct_critical_threshold = 10.0;
      disk_used_pct_activity_threshold = 80.0;
      disk_used_pct_critical_threshold = 90.0;
      gpu_usage_activity_threshold = 80.0;
      gpu_usage_critical_threshold = 90.0;
      ram_pct_activity_threshold = 80.0;
      ram_pct_critical_threshold = 90.0;
      swap_pct_activity_threshold = 80.0;
      swap_pct_critical_threshold = 90.0;
    };
  };
  theme = {
    custom_palette = "ascendancy";
    mode = "dark";
    shell_mode = "follow";
    source = "custom";
    templates = {
      builtin_ids = [ ];
      community_ids = [ ];
      enable_builtin_templates = false;
      enable_community_templates = false;
    };
  };
  wallpaper = {
    directory = "/home/ta/sync/wallpaper/hostCollections/ghost";
    directory_dark = "";
    directory_light = "";
    edge_smoothness = 0.3;
    enabled = true;
    fill_color = "";
    fill_mode = "crop";
    per_monitor_directories = true;
    transition = [
      "honeycomb"
    ];
    transition_duration = 1500.0;
    transition_on_startup = true;
    automation = {
      enabled = true;
      interval_seconds = 1800;
      order = "random";
      recursive = true;
    };
    default = {
      path = "/home/ta/dev/nix/nix-assets/images/wallpapers/zen-01.png";
    };
  };
  weather = {
    effects = true;
    enabled = true;
    refresh_minutes = 15;
    unit = "metric";
  };
  widget = {
    active_window = {
      color = "secondary";
      icon_size = 14.0;
      max_length = 500.0;
      min_length = 80.0;
      title_scroll = "none";
      type = "active_window";
    };
    bar = {
      capsule = true;
      scale = 0.75;
      type = "noctalia/timer:bar";
    };
    date = {
      color = "secondary";
      format = "{:%H:%M  |  %y.%m.%d.%a}";
      icon_color = "secondary";
      type = "clock";
    };
    media = {
      art_size = 16.0;
      max_length = 220.0;
      min_length = 80.0;
      title_scroll = "none";
      type = "media";
    };
    spacer = {
      interactive = false;
      type = "spacer";
    };
    tray = {
      hide_passive = false;
      show_glyph = false;
    };
    workspaces = {
      hide_when_empty = true;
      label_source = "name";
      max_label_chars = 4;
    };
    yubikey-sound = {
      type = "introdus/yubikey-sound-notification:yubikey-sound";
    };
  };
}
