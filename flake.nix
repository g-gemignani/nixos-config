{
  description = "My NixOS configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Codex and Claude Code move faster than a stable release takes fixes.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager.url = "github:nix-community/home-manager/release-26.11";
    # Make sure home-manager uses the same nixpkgs
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Follows nixpkgs. Without it the lock carries a second copy of nixpkgs,
    # which is a download and an evaluation for nothing.
    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # Always-fresh Claude Code, rebuilt hourly from Anthropic's releases.
    # Overrides nixpkgs' (lagging) claude-code via overlays.default below.
    claude-code.url = "github:sadjow/claude-code-nix";
    claude-code.inputs.nixpkgs.follows = "nixpkgs-unstable";
  };

  outputs =
    {
      nixpkgs,
      sops-nix,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      username = "gemignani";
      # The modules that both hosts share.
      common = [
        {
          nixpkgs.config.allowUnfree = true;
          # Replace nixpkgs' claude-code with the hourly-updated flake package.
          nixpkgs.overlays = [
            inputs.claude-code.overlays.default
            (_: _: { inherit (inputs.nixpkgs-unstable.legacyPackages.${system}) codex; })
          ];
        }
        home-manager.nixosModules.home-manager
        ./home.nix
      ];
      # The attribute name is the hostname, so update_all finds the host.
      host =
        hostName: modules:
        nixpkgs.lib.nixosSystem {
          inherit system;
          modules = common ++ modules;
          specialArgs = { inherit username hostName; };
        };
    in
    {
      # One formatter, so `nix fmt` and the editor agree. nixfmt-tree runs
      # nixfmt in the RFC style on every file. Bare nixfmt with no arguments
      # reads stdin, so `nix fmt` waits for input.
      formatter.${system} = pkgs.nixfmt-tree;

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          bashInteractive
          git
          nixd
          nixfmt
          sops
        ];
      };

      nixosConfigurations = builtins.mapAttrs host {
        ${username} = [
          ./nixos/configuration.nix
          sops-nix.nixosModules.sops
        ];
        # The work VM on the company laptop, see nixos/vm.nix.
        "${username}-vm" = [ ./nixos/vm.nix ];
      };
    };
}
