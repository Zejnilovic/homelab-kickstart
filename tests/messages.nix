# Wrong setups must stop the build with a message that says what to do, and a right one, with
# every extra switched on, must not.
{
  nixpkgs,
  pkgs,
  sops-nix,
}:
let
  inherit (nixpkgs) lib;
  example = import ./example/home.nix;

  # The messages of the first machine, given what each machine imports.
  messagesOf =
    home: machineModules:
    let
      machines = lib.mapAttrs (
        name: modules:
        (lib.nixosSystem {
          specialArgs = { inherit home machines; };
          modules = [
            sops-nix.nixosModules.sops
            ../services/base.nix
            ./example/hardware.nix
            {
              networking.hostName = name;
              system.stateVersion = "26.11";
              boot.loader.systemd-boot.enable = true;
            }
          ]
          ++ modules;
        }).config
      ) machineModules;
    in
    map (assertion: assertion.message) (
      lib.filter (assertion: !assertion.assertion) machines.server.assertions
    );

  server = modules: { server = modules; };

  cases = [
    {
      what = "no user";
      messages = messagesOf (example // { user = ""; }) (server [ ]);
      expected = "`user` must be the user you made";
    }
    {
      what = "no SSH key";
      messages = messagesOf (example // { sshKeys = [ ]; }) (server [ ]);
      expected = "`sshKeys` needs at least one public key";
    }
    {
      what = "a private SSH key";
      messages = messagesOf (example // { sshKeys = [ "-----BEGIN OPENSSH PRIVATE KEY-----" ]; }) (
        server [ ]
      );
      expected = "`sshKeys` needs at least one public key";
    }
    {
      what = "no address";
      messages = messagesOf (example // { addresses = { }; }) (server [ ../services/dns.nix ]);
      expected = "`addresses.server` must be this machine's address";
    }
    {
      what = "one app on two machines";
      messages =
        messagesOf
          (
            example
            // {
              addresses = example.addresses // {
                nas = "192.168.1.3";
              };
            }
          )
          {
            server = [
              ../services/dns.nix
              ../apps/mealie.nix
            ];
            nas = [ ../apps/mealie.nix ];
          };
      expected = "More than one machine serves recipes.home.arpa";
    }
    {
      what = "secrets that weren't made yet";
      messages = messagesOf example (server [ ../services/alerts.nix ]);
      expected = "nix run .#secrets";
    }
    {
      what = "sign-on without a domain";
      messages = messagesOf example (server [ ../services/sign-on.nix ]);
      expected = "needs a domain of your own";
    }
    {
      what = "the TPM chip without an encrypted disk";
      messages = messagesOf example (server [ ../services/unlock-with-tpm.nix ]);
      expected = "needs exactly one encrypted disk";
    }
  ];
  unclear = lib.filter (case: !lib.any (lib.hasInfix case.expected) case.messages) cases;

  right = messagesOf example (server [
    ../services/dns.nix
    ../services/start-page.nix
    ../apps/mealie.nix
    ../apps/homebox.nix
    ../apps/paperless.nix
    ../apps/pdf-tools.nix
    ../apps/image-tools.nix
    ../apps/other-devices.nix
    ../services/monitoring.nix
    ../services/tailscale.nix
    ../services/unlock-with-tpm.nix
    { boot.initrd.luks.devices.root.device = "/dev/disk/by-label/encrypted"; }
  ]);
in
assert lib.assertMsg (unclear == [ ]) (
  lib.concatMapStringsSep "\n" (case: ''
    With ${case.what}, no message says "${case.expected}". Messages:
    ${lib.concatStringsSep "\n" case.messages}'') unclear
);
assert lib.assertMsg (right == [ ]) (
  "A right setup is refused:\n" + lib.concatStringsSep "\n" right
);
pkgs.runCommand "messages" { } "touch $out"
