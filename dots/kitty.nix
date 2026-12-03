# kitty, the only terminal. kitty/ holds the same configuration as on the host
# laptop. watcher.py saves the session and colors each tab by its folder.
{ ... }:

{
  xdg.mimeApps = {
    associations.added."x-scheme-handler/terminal" = "kitty.desktop";
    defaultApplications."x-scheme-handler/terminal" = "kitty.desktop";
  };

  programs.kitty = {
    enable = true;
    extraConfig = builtins.readFile ./kitty/kitty.conf;
  };

  # kitty writes last.kitty-session next to these files, so only the two
  # files are links and the folder stays writable.
  xdg.configFile."kitty/watcher.py".source = ./kitty/watcher.py;
}
