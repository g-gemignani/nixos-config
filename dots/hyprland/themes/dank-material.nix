{ lib, pkgs }:

let
  mkTheme = import ./mk-theme.nix { inherit lib pkgs; };
in
mkTheme {
  name = "dank-material";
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
  sansFont = "Inter";
  monoFont = "FiraCode Nerd Font";
  surfaceOverlay = "rgba(33, 31, 36, 0.84)";
  wallpaper = ../wallpapers/dank-material-rain-anime.jpg;
  extraPackages = with pkgs; [
    bibata-cursors
    fira-code
    inter
    materia-theme
    nerd-fonts.fira-code
    papirus-icon-theme
  ];
}
