# Ties the other files together. You rarely need to change it: start with home.nix.
{
  description = "A home server to read, copy and make your own";

  inputs = {
    # NixOS and its packages. `nix flake update` moves to the newest ones of this release.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Keeps passwords and tokens encrypted in this repo: docs/secrets.md.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      sops-nix,
    }:
    let
      inherit (nixpkgs) lib;

      forAllSystems = lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
    in
    {
      # Every folder in machines/ is a machine.
      nixosConfigurations = lib.mapAttrs (
        name: _:
        lib.nixosSystem {
          # What every file can ask for by name, next to the usual `config` and `pkgs`.
          specialArgs = {
            home = import ./home.nix;
            # The finished configuration of every machine. This is how the DNS server
            # and the start page find the apps, whichever machine they run on.
            machines = lib.mapAttrs (_: machine: machine.config) self.nixosConfigurations;
          };
          modules = [
            sops-nix.nixosModules.sops
            ./services/base.nix
            ./machines/${name}
            { networking.hostName = name; }
          ];
        }
      ) (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./machines));

      # `nix run .#apply` and `nix run .#secrets`
      packages = forAllSystems (system: import ./commands { pkgs = nixpkgs.legacyPackages.${system}; });

      # `nix flake check` runs these: docs/testing.md.
      checks.x86_64-linux = import ./tests {
        inherit nixpkgs sops-nix;
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      # `nix fmt` formats all files, `nix develop` opens a shell with the checking tools.
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
      devShells = forAllSystems (system: {
        default =
          with nixpkgs.legacyPackages.${system};
          mkShell {
            packages = [
              actionlint
              deadnix
              nixfmt-tree
              shellcheck
              statix
            ];
          };
      });
    };
}
