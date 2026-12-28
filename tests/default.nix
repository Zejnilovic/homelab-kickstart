# What `nix flake check` runs: docs/testing.md.
{
  nixpkgs,
  pkgs,
  sops-nix,
}:
{
  messages = import ./messages.nix { inherit nixpkgs pkgs sops-nix; };
  quick-start = nixpkgs.lib.nixos.runTest (import ./quick-start.nix { inherit pkgs sops-nix; });
  everything = nixpkgs.lib.nixos.runTest (import ./everything.nix { inherit pkgs sops-nix; });
}
