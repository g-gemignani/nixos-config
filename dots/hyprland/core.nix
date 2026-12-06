{
  config,
  lib,
  pkgs,
  theme,
  ...
}:

let
  terminal = lib.getExe config.programs.kitty.package;
  vm = config.custom.hyprland.vm;
  hyprbars = pkgs.hyprlandPlugins.hyprbars;
  lua = lib.generators.toLua { };
  exec = command: "hl.dsp.exec_cmd(${lua command})";
  cliphist = lib.getExe pkgs.cliphist;
  wlCopy = lib.getExe' pkgs.wl-clipboard "wl-copy";
  brightnessctl = lib.getExe pkgs.brightnessctl;
  flameshot = lib.getExe pkgs.flameshot;
  hyprctl = lib.getExe' config.wayland.windowManager.hyprland.package "hyprctl";
  pgrep = lib.getExe' pkgs.procps "pgrep";
  pkill = lib.getExe' pkgs.procps "pkill";
  wlogoutExe = lib.getExe pkgs.wlogout;
  thunarExe = lib.getExe pkgs.thunar;
  pactl = lib.getExe' pkgs.pulseaudio "pactl";
  launchGnomeControlCenter = pkgs.writeShellScript "launch-gnome-control-center" ''
    set -eu

    export XDG_CURRENT_DESKTOP=GNOME
    export XDG_SESSION_DESKTOP=GNOME

    exec ${lib.getExe pkgs.gnome-control-center}
  '';
  logoutSession = pkgs.writeShellScript "logout-session" ''
    set -eu

    if command -v uwsm >/dev/null 2>&1; then
      exec uwsm stop
    fi

    if [ -n "''${XDG_SESSION_ID-}" ]; then
      exec loginctl terminate-session "$XDG_SESSION_ID"
    fi

    exec ${hyprctl} dispatch exit
  '';
  togglePowerMenu = pkgs.writeShellScriptBin "toggle-power-menu" ''
    set -eu

    if ${pgrep} -x wlogout >/dev/null 2>&1; then
      exec ${pkill} -x wlogout
    fi

    exec ${wlogoutExe} --buttons-per-row 3
  '';
  saveFullscreenScreenshot = pkgs.writeShellScript "save-fullscreen-screenshot" ''
    set -eu

    dir="$HOME/Pictures/Screenshots"
    file="$dir/$(date +%Y-%m-%d-%H%M%S).png"

    mkdir -p "$dir"
    ${flameshot} full -p "$file"
  '';
  # Arrange the screens with wdisplays, then run this. It stores the layout as
  # a kanshi profile for this set of screens, and kanshi applies it when the
  # same screens are connected again.
  # shortcut: rotation is not saved, add "transform" when a screen is rotated.
  saveDisplayLayout = pkgs.writeShellApplication {
    name = "save-display-layout";
    runtimeInputs = [
      pkgs.jq
      pkgs.gnused
      pkgs.coreutils
      pkgs.systemd
    ];
    text = ''
      conf="''${XDG_CONFIG_HOME:-$HOME/.config}/kanshi/config"
      mkdir -p "$(dirname "$conf")"
      touch "$conf"

      monitors=$(${hyprctl} monitors all -j)
      # kanshi matches a screen by "make model serial", so two screens on
      # the same port get two profiles. An empty field is "Unknown" there.
      outputs=$(jq -r '
        def f: if . == "" then "Unknown" else . end;
        sort_by(.name)[]
        | "  output \"\(.make | f) \(.model | f) \(.serial | f)\" "
          + (if .disabled then "disable"
             else "enable mode \(.width)x\(.height)@\(.refreshRate)Hz position \(.x),\(.y) scale \(.scale)" end)
      ' <<<"$monitors")
      name="layout_$(jq -r '[.[] | .make + .model + .serial] | sort | join("|")' <<<"$monitors" | sha1sum | cut -c1-8)"

      # Replace the profile of this set of screens, if one exists.
      sed -i "/^profile $name {/,/^}/d" "$conf"
      printf 'profile %s {\n%s\n}\n' "$name" "$outputs" >>"$conf"

      systemctl --user reload-or-restart kanshi.service
      echo "Saved $name to $conf"
    '';
  };
  swayosd-client = lib.getExe' config.services.swayosd.package "swayosd-client";
  hyprlandTarget = "wayland-session@hyprland.desktop.target";
  dimBrightness = "50%";
  dimTimeoutSeconds = 60;
  lockTimeoutSeconds = 300;
  screenOffTimeoutSeconds = 360;
  sleepTimeoutSeconds = 1800;
in
{
  fonts.fontconfig.enable = true;

  # Every Nix store dir has mtime 0, and the font directory of the user profile
  # keeps the same path across generations. So fontconfig thinks its cache is still valid
  # and never rescans. Drop a font package and it keeps handing out the dead
  # store path, which makes Pango draw boxes instead of glyphs. Force a rescan.
  home.activation.rebuildFontCache = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe' pkgs.fontconfig "fc-cache"} -f
  '';

  systemd.user.services.hyprland-wallpaper = {
    Unit = {
      Description = "Hyprland wallpaper";
      # Stop with the session. Without this, swaybg restarts every second
      # after a logout, because it has no compositor to connect to.
      PartOf = [ hyprlandTarget ];
      After = [ hyprlandTarget ];
    };

    Service = {
      ExecStart = "${lib.getExe pkgs.swaybg} -i ${theme.wallpaper} -m fill";
      Restart = "on-failure";
      RestartSec = 1;
    };

    Install.WantedBy = [ hyprlandTarget ];
  };

  # UWSM reaches this target only in the Hyprland session. The default,
  # graphical-session.target, is also reached by GNOME, where waybar and
  # hypridle fail and restart without end.
  wayland.systemd.target = hyprlandTarget;

  # These modules name graphical-session.target themselves. GNOME has its own
  # agent, tray, Bluetooth panel, drive mounting and battery warning.
  systemd.user.services.blueman-applet.Install.WantedBy = lib.mkForce [ hyprlandTarget ];
  systemd.user.services.udiskie.Install.WantedBy = lib.mkForce [ hyprlandTarget ];
  systemd.user.services.batsignal = lib.mkIf (!vm) {
    Install.WantedBy = lib.mkForce [ hyprlandTarget ];
  };
  systemd.user.services.network-manager-applet.Install.WantedBy = lib.mkForce [ hyprlandTarget ];
  systemd.user.services.polkit-gnome.Install.WantedBy = lib.mkForce [ hyprlandTarget ];

  services.cliphist.enable = true;
  # Needs services.blueman in nixos/desktop.nix for the D-Bus side.
  services.blueman-applet.enable = true;
  # Mounts a removable drive when it is plugged in, with a tray icon.
  services.udiskie.enable = true;
  # Sends a notification at 15 % and at 5 % of battery. The VM has no battery.
  services.batsignal.enable = !vm;
  # Applies the profile in ~/.config/kanshi/config that matches the connected
  # screens. save-display-layout writes those profiles. Home Manager does not
  # own the file, so it stays writable.
  services.kanshi.enable = true;
  # kanshi stops with "failed to parse config file" when the file is missing.
  home.activation.kanshiConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.config/kanshi"
    run touch "$HOME/.config/kanshi/config"
  '';
  services.network-manager-applet.enable = true;
  services.polkit-gnome.enable = true;

  # SUPER + TAB opens a switcher with every window, in order of last use, like
  # Alt+Tab on GNOME. Releasing SUPER goes to the selected window.
  services.hyprshell = {
    enable = true;
    settings = {
      version = 4;
      windows.switch = {
        modifier = "super";
        filter_by = [ ];
      };
    };
  };

  home.packages =
    theme.packages
    ++ (with pkgs; [
      grim
      # Screen recorder with a window, through the screencast portal.
      kooha
      saveDisplayLayout
      pavucontrol
      swaybg
      thunar
      togglePowerMenu
      pkgs.wlogout
    ]);

  xdg.configFile."flameshot/flameshot.ini".text = ''
    [General]
    disabledGrimWarning=true
    useGrimAdapter=true
  '';

  xdg.dataFile."applications/settings.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Version=1.0
    Name=Settings
    Comment=System settings
    Exec=${launchGnomeControlCenter}
    Icon=org.gnome.Settings
    Terminal=false
    Categories=Settings;DesktopSettings;X-Preferences;
  '';

  xdg.configFile."wlogout/layout".text =
    let
      entries = [
        {
          label = "lock";
          action = "loginctl lock-session";
          text = "Lock";
          keybind = "l";
        }
        {
          label = "sleep";
          action = "systemctl suspend";
          text = "Sleep";
          keybind = "s";
        }
        {
          label = "logout";
          action = "${logoutSession}";
          text = "Logout";
          keybind = "e";
        }
        {
          label = "reboot";
          action = "systemctl reboot";
          text = "Reboot";
          keybind = "r";
        }
        {
          label = "shutdown";
          action = "systemctl poweroff";
          text = "Shutdown";
          keybind = "p";
        }
      ];
    in
    lib.concatStringsSep "\n" (map builtins.toJSON entries);

  xdg.configFile."wlogout/style.css".text = theme.wlogoutStyle;

  home.sessionVariables = {
    MOZ_ENABLE_WAYLAND = "1";
    QT_QPA_PLATFORM = "wayland;xcb";
    XCURSOR_SIZE = toString theme.pointerCursor.size;
  };

  gtk = theme.gtk;
  qt = theme.qt;
  home.pointerCursor = theme.pointerCursor;

  services.mako = {
    enable = true;
    settings = theme.makoSettings;
  };

  services.swayosd = {
    enable = true;
    stylePath = pkgs.writeText "swayosd-style.css" theme.swayosdStyle;
  };

  programs.hyprlock = {
    enable = true;
    settings = theme.hyprlockSettings;
  };

  services.hypridle = {
    enable = true;
    settings =
      let
        isLocked = "pgrep -x hyprlock > /dev/null";
        hyprlock = lib.getExe config.programs.hyprlock.package;
      in
      {
        general = {
          lock_cmd = "if ! ${isLocked}; then ${hyprlock}; fi";
          before_sleep_cmd = "loginctl lock-session";
          after_sleep_cmd = "hyprctl dispatch dpms on" + lib.optionalString (!vm) "; ${brightnessctl} -r";
          ignore_dbus_inhibit = false;
        };
        # The VM has no backlight, and a QEMU guest resumes badly from DPMS
        # off or suspend. It does not lock on idle either: the host lock
        # screen already guards it, so a second password only gets in the way.
        listener = lib.optionals (!vm) [
          {
            timeout = dimTimeoutSeconds;
            on-timeout = "${brightnessctl} -s s ${dimBrightness}";
            on-resume = "${brightnessctl} -r";
          }
          {
            timeout = lockTimeoutSeconds;
            on-timeout = "loginctl lock-session";
          }
          {
            timeout = screenOffTimeoutSeconds;
            on-timeout = "hyprctl dispatch dpms off";
            on-resume = "hyprctl dispatch dpms on; ${brightnessctl} -r";
          }
          {
            timeout = sleepTimeoutSeconds;
            on-timeout = "systemctl suspend";
          }
        ];
      };
  };

  programs.wofi = {
    enable = true;
    settings = theme.wofiSettings;
    style = theme.wofiStyle;
  };

  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings = theme.waybarSettings;
    style = theme.waybarStyle;
  };

  wayland.windowManager.hyprland = {
    enable = true;
    # Hyprland 0.57 dropped hyprland.conf and reads only hyprland.lua.
    configType = "lua";
    # Home Manager writes hl.plugin.load at the top of the file, so the
    # hyprbars options and window rules below find the plugin.
    plugins = [ hyprbars ];
    systemd.enable = false;
    # The NixOS GNOME and Hyprland modules install the portals. With a package here, Home
    # Manager points NIX_XDG_DESKTOP_PORTAL_DIR at a directory that holds the
    # Hyprland portal only. GNOME then has no Screenshot portal, and
    # flameshot hangs.
    portalPackage = null;
    xwayland.enable = true;

    settings.config = lib.recursiveUpdate theme.hyprlandConfig (
      {
        xwayland.force_zero_scaling = true;

        input = {
          kb_layout = "de,us";
          kb_options = "grp:ctrl_space_toggle";
          follow_mouse = 1;
          touchpad = {
            natural_scroll = true;
            tap_to_click = true;
          };
        };

        dwindle.preserve_split = true;

        misc = {
          disable_hyprland_logo = true;
          disable_splash_rendering = true;
          on_focus_under_fullscreen = 1;
        };

        binds.movefocus_cycles_fullscreen = true;
      }
      # virtio-gpu with virgl draws hardware cursors wrong and renders slowly.
      # The host viewer already draws the pointer of the absolute tablet, so a
      # second guest pointer only lags behind it.
      // lib.optionalAttrs vm {
        cursor.no_hardware_cursors = true;
        cursor.invisible = true;
        decoration.blur.enabled = false;
      }
    );

    extraConfig =
      theme.hyprlandLua
      + ''
        hl.monitor({ output = "HDMI-A-2", mode = "preferred", position = "0x0", scale = 1 })
        hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto-right", scale = 1 })
        hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

        hl.env("XCURSOR_SIZE", "${toString theme.pointerCursor.size}")

        -- A maximized window (SUPER + F) fills the space below the bar.
        hl.workspace_rule({ workspace = "f[1]", gaps_out = 0, gaps_in = 0 })
        hl.window_rule({
          name = "no-gaps-f1",
          match = { float = false, workspace = "f[1]" },
          border_size = 0,
          rounding = 0,
        })

        local mod = "SUPER"
        local function key(k) return mod .. " + " .. k end

        hl.bind(key("Return"), ${exec terminal})
        hl.bind(key("B"), ${exec "google-chrome-stable"})
        hl.bind(key("comma"), ${exec "${launchGnomeControlCenter}"})
        hl.bind(key("N"), ${exec thunarExe})
        -- Hyprland has no minimize. The yellow title bar button calls
        -- minimize_active, which hides the window in special:minimized. A hidden
        -- window comes back to its workspace when it gets focus, for example from
        -- the SUPER + TAB switcher. SUPER + M brings back the last one hidden.
        local minimizedFrom = {}
        local busy = false
        local function restoreWindow(w)
          busy = true
          local id = minimizedFrom[w.address] or hl.get_active_workspace().id
          minimizedFrom[w.address] = nil
          hl.dispatch(hl.dsp.focus({ window = "address:" .. w.address }))
          hl.dispatch(hl.dsp.window.move({ workspace = tostring(id) }))
          busy = false
        end
        function minimize_active()
          local w = hl.get_active_window()
          if not w or not w.workspace or w.workspace.special then return end
          busy = true
          minimizedFrom[w.address] = w.workspace.id
          hl.dispatch(hl.dsp.window.move({ workspace = "special:minimized" }))
          hl.dispatch(hl.dsp.workspace.toggle_special("minimized"))
          busy = false
        end
        hl.on("window.active", function(w)
          if not busy and w and w.workspace and w.workspace.name == "special:minimized" then
            restoreWindow(w)
          end
        end)
        hl.bind(key("M"), function()
          local wins = hl.get_windows({ workspace = "special:minimized" })
          if #wins == 0 then return end
          table.sort(wins, function(a, b) return a.focus_history_id < b.focus_history_id end)
          restoreWindow(wins[1])
        end)
        hl.bind(key("SPACE"), ${exec "wofi --show drun"})
        hl.bind(key("BackSpace"), ${exec (lib.getExe config.programs.hyprlock.package)})
        hl.bind(key("L"), ${
          exec ("loginctl lock-session" + lib.optionalString (!vm) " && systemctl suspend")
        })
        hl.bind(key("Q"), hl.dsp.window.close())
        hl.bind(key("F"), hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
        hl.bind(key("SHIFT + F"), hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
        hl.bind(key("V"), hl.dsp.window.float({ action = "toggle" }))
        hl.bind(key("P"), hl.dsp.window.pseudo())
        hl.bind(key("G"), hl.dsp.group.toggle())
        hl.bind(key("bracketleft"), hl.dsp.group.prev())
        hl.bind(key("bracketright"), hl.dsp.group.next())
        hl.bind(key("SHIFT + V"), ${exec "${cliphist} list | wofi --dmenu | ${cliphist} decode | ${wlCopy}"})
        -- SUPER + Left/Right go to the previous or next workspace.
        hl.bind(key("left"), hl.dsp.focus({ workspace = "r-1" }))
        hl.bind(key("right"), hl.dsp.focus({ workspace = "r+1" }))
        hl.bind(key("up"), hl.dsp.focus({ direction = "up" }))
        hl.bind(key("down"), hl.dsp.focus({ direction = "down" }))
        hl.bind(key("SHIFT + up"), hl.dsp.window.move({ direction = "up" }))
        hl.bind(key("SHIFT + down"), hl.dsp.window.move({ direction = "down" }))
        -- SUPER + SHIFT + Left/Right take the window to the next workspace and follow it.
        hl.bind(key("SHIFT + left"), hl.dsp.window.move({ workspace = "r-1" }))
        hl.bind(key("SHIFT + right"), hl.dsp.window.move({ workspace = "r+1" }))
        for i = 1, 5 do
          hl.bind(key(i), hl.dsp.focus({ workspace = i }))
          hl.bind(key("SHIFT + " .. i), hl.dsp.window.move({ workspace = i }))
        end
        hl.bind("Print", ${exec "${saveFullscreenScreenshot}"})
        hl.bind("SHIFT + Print", ${exec "${flameshot} gui"})

        hl.bind("XF86AudioRaiseVolume", ${exec "${pactl} set-sink-volume @DEFAULT_SINK@ +5%; ${swayosd-client} --output-volume +0"}, { locked = true, repeating = true })
        hl.bind("XF86AudioLowerVolume", ${exec "${pactl} set-sink-volume @DEFAULT_SINK@ -5%; ${swayosd-client} --output-volume +0"}, { locked = true, repeating = true })
        hl.bind("XF86AudioMute", ${exec "${pactl} set-sink-mute @DEFAULT_SINK@ toggle; ${swayosd-client} --output-volume +0"}, { locked = true })
        hl.bind("XF86AudioMicMute", ${exec "${pactl} set-source-mute @DEFAULT_SOURCE@ toggle; ${swayosd-client} --input-volume +0"}, { locked = true })

        hl.bind(key("mouse:272"), hl.dsp.window.drag(), { mouse = true })
        hl.bind(key("mouse:273"), hl.dsp.window.resize(), { mouse = true })
      ''
      # The VM has no backlight.
      + lib.optionalString (!vm) ''
        hl.bind("XF86MonBrightnessUp", ${exec "${brightnessctl} s +10%; ${swayosd-client} --brightness +0"}, { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessDown", ${exec "${brightnessctl} s 10%-; ${swayosd-client} --brightness +0"}, { locked = true, repeating = true })
      ''
      # Short animations, because virgl renders slowly.
      + lib.optionalString vm ''
        for _, leaf in ipairs({ "windows", "windowsOut", "border", "fade", "workspaces" }) do
          hl.animation({ leaf = leaf, enabled = true, speed = 2, bezier = "easeOut" })
        end
      '';
  };
}
