# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).
{ ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./common.nix
    ./personal.nix
    ./vpn.nix
    ./disk-encryption.nix
  ];

  # The ESP is 487 MB and each generation puts a kernel and an initrd on it.
  # Without a limit the partition fills up and the next rebuild fails.
  boot.loader.systemd-boot.configurationLimit = 10;

  # Firmware updates for the laptop: fwupdmgr refresh, then fwupdmgr update.
  services.fwupd.enable = true;

  # sops-nix derives the age key in .sops.yaml from the SSH host key. Nobody
  # logs in over SSH, so make the key and do not run sshd.
  services.openssh.generateHostKeys = true;

  # polkit and sudo are on by default. Only hyprlock needs a line: it must
  # authenticate against PAM to unlock the screen.
  security.pam.services.hyprlock = { };

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05"; # Did you read the comment?

}
