# The helper scripts that the Hyprland session calls. core.nix and keybinds.nix
# import this file.
{
  config,
  lib,
  pkgs,
}:

let
  flameshot = lib.getExe pkgs.flameshot;
  hyprctl = lib.getExe' config.wayland.windowManager.hyprland.package "hyprctl";
  pgrep = lib.getExe' pkgs.procps "pgrep";
  pkill = lib.getExe' pkgs.procps "pkill";
  wlogoutExe = lib.getExe pkgs.wlogout;
in
{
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

    exec ${hyprctl} dispatch 'hl.dsp.exit()'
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
}
