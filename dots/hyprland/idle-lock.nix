# The lock screen, and what happens when nobody touches the machine.
{
  config,
  lib,
  pkgs,
  hyprlandTheme,
  ...
}:

let
  vm = config.custom.hyprland.vm;
  brightnessctl = lib.getExe pkgs.brightnessctl;
  dimBrightness = "50%";
  dimTimeoutSeconds = 60;
  lockTimeoutSeconds = 300;
  screenOffTimeoutSeconds = 360;
  sleepTimeoutSeconds = 1800;
  # With a Lua configuration, hyprctl runs the argument of dispatch as Lua.
  dpms = action: "hyprctl dispatch 'hl.dsp.dpms({ action = \"${action}\" })'";
in
{
  programs.hyprlock = {
    enable = true;
    settings = hyprlandTheme.hyprlockSettings;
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
          after_sleep_cmd = dpms "on" + lib.optionalString (!vm) "; ${brightnessctl} -r";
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
            on-timeout = dpms "off";
            on-resume = "${dpms "on"}; ${brightnessctl} -r";
          }
          {
            timeout = sleepTimeoutSeconds;
            on-timeout = "systemctl suspend";
          }
        ];
      };
  };
}
