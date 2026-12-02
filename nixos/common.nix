# What the laptop and the work VM share: the modules, the boot loader, the
# user and the cleanup of /tmp.
{ username, ... }:

{
  imports = [
    ./desktop.nix
    ./network.nix
    ./nix-settings.nix
    ./packages.nix
  ];

  # canTouchEfiVariables is off, so systemd-boot installs the fallback
  # loader. The disk then boots even with fresh EFI variables.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false;

  # Set a password with passwd after the first boot.
  users.users.${username} = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  # Claude Code scratchpads and viewer images reached 6.5 GB in /tmp. Delete
  # files older than 2 days. The age is per file, so live sessions keep theirs.
  systemd.tmpfiles.rules = [
    "e /tmp/claude-1000 - - - 2d"
    "e /tmp/claude-viewer - - - 2d"
  ];
}
