{ lib, pkgs, ... }:

{
  imports = [
    ./hyprland/core.nix
    ./hyprland/idle-lock.nix
  ];

  options.custom.hyprland.vm = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Fit Hyprland to a QEMU guest: no backlight, no suspend, no hardware cursor, less GPU work.";
  };

  config._module.args.hyprlandTheme = import ./hyprland/theme.nix { inherit lib pkgs; };
}
