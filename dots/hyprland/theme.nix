# The colors, the fonts and the program styles of the Hyprland session. GTK, Qt
# and the cursor in here also reach GNOME, see dots/gnome.nix.
{ lib, pkgs }:

let
  colors = {
    background = "#141218";
    surface = "#211f24";
    surfaceAlt = "#2b292f";
    surfaceBright = "#36343a";
    border = "#948f99";
    text = "#d4d4d4";
    muted = "#808080";
    primary = "#d0bcff";
  };
  surfaceOverlay = "rgba(33, 31, 36, 0.84)";
  sansFont = "Inter";
  monoFont = "FiraCode Nerd Font";
  gtkTheme = {
    name = "Materia-dark";
    package = pkgs.materia-theme;
  };
  rgb = color: "rgb(${lib.removePrefix "#" color})";
  rgba = color: alpha: "rgba(${lib.removePrefix "#" color}${alpha})";
in
{
  wallpaper = ./wallpapers/dank-material-rain-anime.jpg;

  packages = with pkgs; [
    bibata-cursors
    fira-code
    inter
    materia-theme
    nerd-fonts.fira-code
    papirus-icon-theme
  ];

  gtk = {
    enable = true;
    gtk4.theme = gtkTheme;
    font = {
      name = sansFont;
      size = 11;
    };
    theme = gtkTheme;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

  qt = {
    enable = true;
    # Qt's own GTK 3 theme. Nixpkgs 26.11 removed the gtk2 style plugins.
    platformTheme.name = "gtk3";
  };

  pointerCursor = {
    enable = true;
    gtk.enable = true;
    x11.enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Ice";
    size = 24;
  };

  makoSettings = {
    anchor = "top-center";
    background-color = "${colors.surface}dd";
    border-color = "${colors.primary}ff";
    border-radius = 10;
    border-size = 2;
    default-timeout = 8000;
    font = "${sansFont} 11";
    height = 140;
    icons = true;
    layer = "overlay";
    padding = "12,18";
    text-color = colors.text;
    width = 420;
  };

  swayosdStyle = ''
    window {
      padding: 0 1em;
      border-radius: 999px;
      background-color: ${colors.surface};
      border: 1px solid ${colors.border};
      opacity: 0.92;
    }

    #container {
      margin: 1em;
    }

    image {
      color: ${colors.primary};
      opacity: 0.95;
    }

    image:disabled {
      color: ${colors.muted};
      opacity: 0.75;
    }

    label {
      color: ${colors.text};
    }

    progress {
      min-height: inherit;
      border-radius: inherit;
      border: none;
      background-color: ${colors.primary};
      opacity: 0.95;
    }

    progressbar {
      min-height: 0.55em;
      border-radius: inherit;
      background-color: transparent;
      border: none;
      opacity: 0.9;
    }

    progressbar:disabled {
      opacity: 0.55;
    }

    trough {
      min-height: inherit;
      border-radius: inherit;
      border: none;
      background-color: ${colors.surfaceBright};
      opacity: 1;
    }
  '';

  hyprlockSettings = {
    general = {
      disable_loading_bar = true;
      hide_cursor = true;
    };
    animations = {
      enabled = true;
      bezier = [ "easeOut,0.22,1,0.36,1" ];
      animation = [
        "fade,1,4,easeOut"
        "inputField,1,4,easeOut"
      ];
    };
    background = {
      monitor = "";
      path = "screenshot";
      blur_passes = 3;
      blur_size = 8;
      brightness = 0.72;
    };
    input-field = [
      {
        monitor = "";
        size = "320, 56";
        position = "0, -40";
        halign = "center";
        valign = "center";
        dots_center = true;
        dots_size = 0.2;
        dots_spacing = 0.22;
        outer_color = rgb colors.primary;
        inner_color = rgb colors.surface;
        font_color = rgb colors.text;
        check_color = rgb colors.primary;
        fail_color = "rgb(ff6b81)";
        outline_thickness = 2;
        fade_on_empty = false;
        placeholder_text = "Password";
        fail_text = "Authentication failed";
        capslock_color = rgb colors.primary;
      }
    ];
    label = [
      {
        monitor = "";
        text = "$TIME";
        color = rgb colors.text;
        font_family = sansFont;
        font_size = 72;
        position = "0, 120";
        halign = "center";
        valign = "center";
      }
      {
        monitor = "";
        text = "cmd[update:60000] date '+%A, %d %B'";
        color = rgb colors.muted;
        font_family = sansFont;
        font_size = 20;
        position = "0, 45";
        halign = "center";
        valign = "center";
      }
    ];
  };

  wofiSettings = {
    allow_images = true;
    columns = 2;
    image_size = 40;
    insensitive = true;
    matching = "multi-contains";
    prompt = "Search";
  };

  wofiStyle = ''
    * {
      font-family: ${sansFont}, ${monoFont};
      font-size: 14px;
    }

    window {
      margin: 0;
      padding: 18px;
      border: 2px solid ${colors.primary};
      border-radius: 18px;
      background-color: ${colors.surface};
      color: ${colors.text};
    }

    #outer-box {
      margin: 0;
      padding: 0;
    }

    #input {
      margin: 0 0 16px 0;
      padding: 14px 16px;
      border: none;
      border-radius: 12px;
      background-color: ${colors.surfaceAlt};
      color: ${colors.text};
    }

    #entry {
      margin: 6px 0;
      padding: 12px 14px;
      border-radius: 12px;
    }

    #entry:selected {
      background-color: ${colors.primary};
      color: ${colors.background};
    }

    #text {
      color: inherit;
    }

    #img {
      margin-right: 12px;
    }
  '';

  waybarSettings = {
    mainBar = {
      exclusive = true;
      # Flat and full width, like the GNOME top bar.
      height = 30;
      layer = "top";
      position = "top";
      modules-left = [ "hyprland/workspaces" ];
      modules-center = [ "clock" ];
      modules-right = [
        "hyprland/language"
        "pulseaudio"
        "group/system"
        "tray"
        "custom/power"
      ];

      # A click on SYS opens the drawer with the system modules.
      "group/system" = {
        orientation = "inherit";
        drawer = {
          click-to-reveal = true;
          transition-left-to-right = false;
        };
        modules = [
          "custom/system"
          "battery"
          "power-profiles-daemon"
          "network"
          "cpu"
          "memory"
        ];
      };

      "custom/system" = {
        format = "SYS";
        tooltip = false;
      };

      "hyprland/workspaces" = {
        active-only = false;
        all-outputs = false;
        format = "{name}";
        on-click = "activate";
        persistent-workspaces = {
          "*" = 5;
        };
      };

      clock = {
        format = "{:%H:%M  %d/%m}";
        tooltip-format = "<tt><small>{calendar}</small></tt>";
      };

      cpu = {
        format = "CPU {usage}%";
        interval = 5;
      };

      memory = {
        format = "RAM {}%";
        interval = 5;
      };

      network = {
        format-wifi = "WiFi {essid}";
        format-ethernet = "LAN";
        format-disconnected = "Offline";
        tooltip-format = "{ifname} {ipaddr}/{cidr}";
      };

      pulseaudio = {
        format = "VOL {volume}%";
        format-muted = "MUTED";
        on-click = "pavucontrol";
      };

      # Without a minimum width, GTK squeezes the two letters to "...".
      "hyprland/language" = {
        format = "{short}";
        min-length = 2;
      };
      # Waybar hides this module on a machine with no battery, like the VM.
      battery = {
        format = "BAT {capacity}%";
        format-charging = "CHG {capacity}%";
        states = {
          warning = 20;
          critical = 10;
        };
      };
      # A click moves to the next profile of power-profiles-daemon.
      "power-profiles-daemon" = {
        format = "{profile}";
        tooltip-format = "Power profile: {profile}";
      };
      tray = {
        spacing = 10;
      };

      "custom/power" = {
        format = "PWR";
        on-click = "toggle-power-menu";
        tooltip = false;
      };
    };
  };

  wlogoutStyle = ''
    window {
      background: rgba(0, 0, 0, 0.45);
    }

    button {
      background: ${surfaceOverlay};
      border: 1px solid ${colors.border};
      border-radius: 18px;
      box-shadow: none;
      color: ${colors.text};
      font-family: ${sansFont}, ${monoFont};
      font-size: 18px;
      margin: 14px;
      min-height: 96px;
      min-width: 180px;
      padding: 18px 24px;
    }

    button:focus,
    button:hover {
      background: ${colors.surfaceBright};
      border-color: ${colors.primary};
      color: ${colors.text};
    }

    #shutdown,
    #reboot,
    #logout,
    #sleep,
    #lock {
      background-image: none;
    }
  '';

  waybarStyle = ''
    * {
      border: none;
      border-radius: 0;
      font-family: ${sansFont}, ${monoFont};
      font-size: 13px;
      min-height: 0;
    }

    window#waybar {
      background: ${colors.background};
      color: ${colors.text};
    }

    .modules-left,
    .modules-center,
    .modules-right {
      padding: 0 6px;
    }

    #workspaces button,
    #clock,
    #pulseaudio,
    #network,
    #language,
    #battery,
    #power-profiles-daemon,
    #cpu,
    #memory,
    #tray,
    #custom-system,
    #custom-power {
      color: ${colors.text};
      margin: 3px 2px;
      padding: 0 10px;
      border-radius: 8px;
    }

    #workspaces button {
      background: transparent;
      color: ${colors.muted};
    }

    #workspaces button.active {
      background: ${colors.primary};
      color: ${colors.background};
    }

    #workspaces button:hover,
    #pulseaudio:hover,
    #network:hover,
    #cpu:hover,
    #memory:hover,
    #custom-system:hover,
    #custom-power:hover,
    #clock:hover {
      background: ${colors.surfaceBright};
      color: ${colors.text};
    }

    #battery.critical:not(.charging) {
      background: #ff6b81;
      color: ${colors.background};
    }
  '';

  # Hyprland 0.57 reads only Lua. hyprlandConfig becomes one hl.config({ ... })
  # call. hyprlandLua holds the calls that are not plain options.
  hyprlandConfig = {
    plugin.hyprbars = {
      bar_color = rgba colors.surface "dd";
      col.text = rgb colors.primary;
      bar_height = 25;
      bar_text_font = sansFont;
      bar_text_size = 11;
      bar_part_of_window = false;
      bar_precedence_over_border = false;
    };

    general = {
      border_size = 2;
      gaps_in = 10;
      gaps_out = 16;
      col = {
        active_border = rgb colors.primary;
        inactive_border = rgb colors.border;
      };
      layout = "dwindle";
    };

    decoration = {
      active_opacity = 1.0;
      inactive_opacity = 0.92;
      rounding = 14;
      shadow.enabled = false;
    };

    animations.enabled = true;
  };

  hyprlandLua = ''
    hl.curve("easeOut", { type = "bezier", points = { {0.22, 1}, {0.36, 1} } })
    hl.animation({ leaf = "windows",    enabled = true, speed = 5, bezier = "easeOut" })
    hl.animation({ leaf = "windowsOut", enabled = true, speed = 5, bezier = "easeOut", style = "popin 80%" })
    hl.animation({ leaf = "border",     enabled = true, speed = 8, bezier = "easeOut" })
    hl.animation({ leaf = "fade",       enabled = true, speed = 5, bezier = "easeOut" })
    hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "easeOut" })

    for _, namespace in ipairs({ "waybar", "notifications", "launcher" }) do
      hl.layer_rule({ match = { namespace = namespace }, blur = true, ignore_alpha = 0 })
    end

    hl.plugin.hyprbars.add_button({ bg_color = "rgb(ff6b81)", fg_color = "${rgb colors.background}", size = 12, icon = "", action = "hyprctl dispatch 'hl.dsp.window.close()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(f9e2af)", fg_color = "${rgb colors.background}", size = 12, icon = "", action = "hyprctl eval 'minimize_active()'" })
    hl.plugin.hyprbars.add_button({ bg_color = "rgb(a6e3a1)", fg_color = "${rgb colors.background}", size = 12, icon = "", action = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })']] })

    hl.window_rule({ match = { float = true }, ["hyprbars:no_bar"] = true })
    hl.window_rule({ match = { focus = false }, ["hyprbars:bar_color"] = "${rgba colors.surface "dd"}", ["hyprbars:title_color"] = "${rgb colors.primary}" })
    hl.window_rule({ match = { focus = true }, ["hyprbars:bar_color"] = "${rgba colors.primary "ee"}", ["hyprbars:title_color"] = "${rgb colors.background}" })
    hl.window_rule({ match = { class = "^(pavucontrol)$" }, float = true, size = "900 600" })
    hl.window_rule({ match = { class = "^(org\\.gnome\\.Calculator)$" }, float = true })
  '';
}
