# The two commands, `nix run .#apply` and `nix run .#secrets`. Building them also checks the
# scripts for common mistakes (ShellCheck).
{ pkgs }:
let
  command =
    name: tools:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = [
        pkgs.git
        pkgs.jq
        pkgs.nix
      ]
      ++ tools;
      runtimeEnv.NIX_CONFIG = "extra-experimental-features = nix-command flakes";
      text = builtins.readFile ./${name}.sh;
    };
in
{
  apply = command "apply" (
    [
      pkgs.dig
      pkgs.nixos-rebuild-ng
    ]
    ++ pkgs.lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.iproute2
  );

  secrets = command "secrets" [
    pkgs.age
    pkgs.nano
    pkgs.openssl
    pkgs.sops
    pkgs.yq-go
  ];
}
