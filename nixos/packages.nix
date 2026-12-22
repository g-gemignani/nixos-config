# What is installed system-wide, plus the modules that wrap a package.
{ pkgs, ... }:

{
  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    p7zip
    zip
    unzip
    wget
    git
    gh
    glab
    # The simple-english hook of claude-config parses its input with jq.
    jq
    htop
    tmux
    tree
    silver-searcher-ng
    # Chrome crashes on Wayland with GTK4. GTK3 is stable.
    (google-chrome.override { commandLineArgs = "--gtk-version=3"; })
    flameshot
    dnsutils
    rar
    unar
    # coding
    # Pillow is for the viewer mod, which decodes images with python3 -I
    (python3.withPackages (ps: [ ps.pillow ]))
    uv
    code-cursor
    claude-code
    wdisplays
    # sops for encrypting/decrypting secrets stored in the repo
    sops
    lsof
    # office
    onlyoffice-desktopeditors
    xournalpp
  ];

  hardware.graphics.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };
  # GNOME starts its own SSH agent and takes SSH_AUTH_SOCK for it. Without it,
  # the login shell points the whole session at gpg-agent.
  services.gnome.gcr-ssh-agent.enable = false;
}
