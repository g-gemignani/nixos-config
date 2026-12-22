# The key, media key and mouse binds of Hyprland, as Lua text. core.nix puts it
# into the Hyprland configuration.
{
  config,
  lib,
  pkgs,
  scripts,
}:

let
  vm = config.custom.hyprland.vm;
  inherit (scripts) launchGnomeControlCenter saveFullscreenScreenshot;
  terminal = lib.getExe config.programs.kitty.package;
  lua = lib.generators.toLua { };
  exec = command: "hl.dsp.exec_cmd(${lua command})";
  cliphist = lib.getExe pkgs.cliphist;
  wlCopy = lib.getExe' pkgs.wl-clipboard "wl-copy";
  brightnessctl = lib.getExe pkgs.brightnessctl;
  flameshot = lib.getExe pkgs.flameshot;
  thunarExe = lib.getExe pkgs.thunar;
  pactl = lib.getExe' pkgs.pulseaudio "pactl";
  swayosd-client = lib.getExe' config.services.swayosd.package "swayosd-client";
in
''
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
