# The Hyprland session: its services, packages and window manager settings.
# The rest is in theme.nix, scripts.nix, keybinds.nix and idle-lock.nix.
{
  config,
  lib,
  pkgs,
  hyprlandTheme,
  ...
}:

let
  theme = hyprlandTheme;
  scripts = import ./scripts.nix { inherit config lib pkgs; };
  inherit (scripts)
    launchGnomeControlCenter
    logoutSession
    saveDisplayLayout
    togglePowerMenu
    ;
  vm = config.custom.hyprland.vm;
  hyprbars = pkgs.hyprlandPlugins.hyprbars;
  hyprlandTarget = "wayland-session@hyprland.desktop.target";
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
      ]
      # A QEMU guest resumes badly from suspend.
      ++ lib.optional (!vm) {
        label = "sleep";
        action = "systemctl suspend";
        text = "Sleep";
        keybind = "s";
      }
      ++ [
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

      ''
      + import ./keybinds.nix {
        inherit
          config
          lib
          pkgs
          scripts
          ;
      }
      # Short animations, because virgl renders slowly.
      + lib.optionalString vm ''
        for _, leaf in ipairs({ "windows", "windowsOut", "border", "fade", "workspaces" }) do
          hl.animation({ leaf = leaf, enabled = true, speed = 2, bezier = "easeOut" })
        end
      '';
  };
}
