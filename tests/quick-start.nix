# The quick start from the README: machines/server just as it is in the repo, with home.nix
# filled in. No domain, no secrets. A laptop on the same network uses it.
{ pkgs, sops-nix }:
let
  home = import ./example/home.nix;
in
{
  name = "quick-start";
  hostPkgs = pkgs;

  nodes = {
    server =
      { nodes, ... }:
      {
        imports = [
          sops-nix.nixosModules.sops
          ../services/base.nix
          ../machines/server
        ];
        disabledModules = [ ../machines/server/hardware.nix ];
        _module.args = {
          inherit home;
          machines = { inherit (nodes) server; };
        };
        nixpkgs.hostPlatform = "x86_64-linux";
        virtualisation = {
          cores = 2;
          memorySize = 2048;
          # A hardware watchdog, as most real machines have.
          qemu.options = [ "-device i6300esb" ];
        };
        boot.kernelModules = [ "i6300esb" ];
      };

    laptop = {
      environment.systemPackages = [ pkgs.dig ];
      networking.nameservers = [ home.addresses.server ];
    };
  };

  testScript = ''
    ADDRESS = "${home.addresses.server}"

    def everything_answers():
        for name in ["start.home.arpa", "recipes.home.arpa"]:
            laptop.wait_until_succeeds(f"dig +short @{ADDRESS} {name} | grep -Fx {ADDRESS}", timeout=120)
            # --insecure: the certificate is Caddy's own, which is what browsers warn about.
            laptop.wait_until_succeeds(f"curl --insecure -fsSL -o /dev/null https://{name}", timeout=120)

    laptop.start()
    server.start(allow_reboot=True)
    server.wait_for_unit("multi-user.target")

    with subtest("the names work and the pages open"):
        everything_answers()

    with subtest("the start page links to the app"):
        laptop.succeed("curl --insecure -fsS https://start.home.arpa/api/services | grep -F https://recipes.home.arpa")

    with subtest("only SSH, DNS and web pages can be reached"):
        ports = server.succeed("ss -tlnH | awk '{print $4}' | grep -vE '^(127\\.|\\[::1\\])' | sed 's/.*://' | sort -un").split()
        assert ports == ["22", "53", "80", "443"], f"listening on the network: {ports}"

    with subtest("nothing failed"):
        failed = server.succeed("systemctl --failed --plain --no-legend")
        assert failed == "", failed

    with subtest("it comes back by itself after a freeze"):
        # systemd stops doing anything, and so stops telling the watchdog that all is well.
        server.execute("sync; kill -SEGV 1", check_return=False)
        laptop.wait_until_fails(f"dig +short +time=1 +tries=1 @{ADDRESS} start.home.arpa | grep -Fx {ADDRESS}", timeout=120)
        server.connected = False
        everything_answers()
  '';
}
