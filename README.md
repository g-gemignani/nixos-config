# nixos-config

The NixOS and Home Manager configuration for two machines: a laptop and a work
VM. Each system is built straight from this repository. Nothing is copied to
`/etc/nixos`.

## Layout

| Path | What it holds |
|---|---|
| `flake.nix` | Inputs, and the two hosts: the laptop `gemignani` and the work VM `gemignani-vm` |
| `nixos/` | System modules, one subject per file |
| `home.nix` | The Home Manager user, and the dotfiles it writes |
| `dots/` | Per-program user configuration |
| `vpn/` | Tunnel definitions and the public OpenVPN profiles |
| `secrets/` | sops-encrypted files. Never commit plain text here |

`nixos/configuration.nix` is the laptop and `nixos/vm.nix` is the work VM.
Both import `nixos/common.nix`, which holds what the two hosts share. `home.nix`
imports the files in `dots/`.

## Daily use

Rebuild the system with the `update-all` helper, which `dots/bashrc` defines:

```bash
update-all              # rebuild from the current flake.lock
update-all --upgrade    # run `nix flake update` first
```

The helper builds, activates the result for this session, and asks before it
makes the result the default boot generation. If the answer is no, a reboot
returns you to the generation you started from.

The same job by hand:

```bash
sudo nixos-rebuild test   --flake ".#$(hostname)"   # activate, do not touch boot
sudo nixos-rebuild switch --flake ".#$(hostname)"   # activate and make it default
sudo nixos-rebuild build  --flake ".#$(hostname)"   # build only, change nothing
```

CAUTION: A flake build reads git-tracked files only. A new file is invisible
to the rebuild until `git add` picks it up. A commit is not needed. `update-all`
warns about untracked files before it builds.

## Before you commit

```bash
nix fmt                 # nixfmt, the RFC style, on every file
validate-nix-config     # shellcheck, flake check, and the two entry points
```

CI runs the same steps, plus a full evaluation of the system closure. It does
not build the closure: GNOME, Hyprland, wine and steam do not fit on a free
runner.

## Theme

`dots/hyprland/theme.nix` holds the colors, the fonts and the program styles of
the desktop. The terminal, kitty, does not follow it. `dots/kitty/` holds the
same configuration as kitty on the host laptop.

## VPN

`vpn/regions.nix` is the only place a tunnel is named. Each entry becomes a
systemd unit, `vpn-<key>.service`. The `vpn` function in `dots/bashrc`
controls one tunnel by its key:

```bash
vpn start it     vpn stop it     vpn status it
```

Two tunnels cannot run together: each unit conflicts with the others, because
they fight over the default route.

A kill switch unit comes up with a tunnel that asks for it. While it is up, the
only traffic that leaves the machine is the tunnel, the local network, and the
handshake that brings the tunnel back. It stops when the last tunnel stops.

WARNING: Do not put a profile that carries a private key in `vpn/`. The Nix
store is world readable. Put the whole `.ovpn` file in sops and name it with
`ovpnSecret`. Read the comment at the top of `vpn/regions.nix`.

## Secrets

`secrets/vpn_secrets.yaml` is encrypted with sops. `.sops.yaml` gives the
recipients: a GPG key, and the age key of the host.

Either key opens the file. After you change the recipients, run this command
on a machine that can already open the file:

```bash
sops updatekeys secrets/vpn_secrets.yaml
```

The age key comes from the SSH host key of the laptop.
`services.openssh.generateHostKeys` makes that key, and `sshd` does not run.

## First install

`install.sh` restores GPG material from a backup folder, then offers the first
rebuild. Read it before you run it.
