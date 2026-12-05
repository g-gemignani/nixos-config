# Display manager, the two sessions, sound, input, fonts and portals.
{
  config,
  lib,
  pkgs,
  ...
}:

{
  # Set your time zone.
  time.timeZone = "Europe/Berlin";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "de";
  };

  # No services.xserver.enable: GDM and both sessions run on Wayland, and
  # XWayland covers the X11 apps.

  # Expose both GNOME and Hyprland in the greeter.
  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "gnome";
  services.desktopManager.gnome.enable = true;
  # kitty from dots/kitty.nix is the only terminal.
  environment.gnome.excludePackages = [ pkgs.gnome-console ];
  # GNOME and Hyprland (through UWSM) open a terminal with xdg-terminal-exec.
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "kitty.desktop" ];
  };

  # Enable Hyprland.
  programs.hyprland = {
    enable = true;
    withUWSM = true;
    xwayland.enable = true; # For X11 app compatibility.
  };

  # The Hyprland package ships a plain session next to the uwsm one. The
  # Hyprland services bind to the uwsm session, so the plain one does not work.
  # shortcut: replaces the whole list, so a new desktop needs its session here.
  services.displayManager.sessionPackages = lib.mkForce [
    pkgs.gnome-session.sessions
    (pkgs.symlinkJoin {
      name = "hyprland-uwsm-session";
      paths = [ config.programs.hyprland.package ];
      postBuild = ''rm "$out/share/wayland-sessions/hyprland.desktop"'';
      passthru.providedSessions = [ "hyprland-uwsm" ];
    })
  ];

  # Keep the greeter and Wayland session on the same keyboard layouts.
  services.xserver.xkb.layout = "de,us";
  services.xserver.xkb.options = "grp:ctrl_space_toggle";

  # Enable sound via PipeWire.
  services.pipewire = {
    enable = true;
    audio.enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };

  fonts = {
    packages = with pkgs; [
      dejavu_fonts
      fira
      liberation_ttf
      nerd-fonts.fira-mono
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      # Ubuntu Mono, the font of dots/kitty/kitty.conf.
      ubuntu-classic
    ];
    fontconfig = {
      antialias = true;
      defaultFonts = {
        sansSerif = [
          "Fira Sans"
          "Noto Sans"
        ];
        serif = [ "Noto Serif" ];
        monospace = [
          "FiraMono Nerd Font"
          "Noto Sans Mono"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
      hinting = {
        enable = true;
        style = "slight";
      };
      subpixel = {
        lcdfilter = "default";
        rgba = "rgb";
      };
    };
  };

  # The D-Bus service of blueman. GNOME has its own Bluetooth panel. The
  # applet for the Hyprland session is in dots/hyprland/core.nix.
  services.blueman.enable = true;

  # Keep generic Wayland app support enabled across desktop sessions.
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };

  # No xdg.portal block. The GNOME and Hyprland modules turn portals on and
  # add the gnome, gtk and hyprland portals themselves.
}
