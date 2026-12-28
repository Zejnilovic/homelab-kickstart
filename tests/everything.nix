# A home with everything switched on, spread over two machines, with a domain of its own.
#
# Different from a real one: no internet, throwaway secrets, and a certificate from a
# throwaway authority instead of Let's Encrypt. The laptop plays ntfy.sh, which passes on
# alerts, and the computer that keeps the backups.
{ pkgs, sops-nix }:
let
  home = {
    user = "alex";
    inherit (import ./example/home.nix) sshKeys;
    # What the test gives them, by the alphabet: laptop is .1.
    addresses = {
      nas = "192.168.1.2";
      server = "192.168.1.3";
    };
    domain = "home.test";
    dnsProvider = "cloudflare";
    timeZone = "Europe/London";
  };

  # Made during the build, so that no key is in the repo.
  secrets =
    pkgs.runCommand "test-secrets"
      {
        nativeBuildInputs = [
          pkgs.age
          pkgs.openssl
          pkgs.sops
        ];
      }
      ''
        mkdir $out
        age-keygen -o $out/age-key
        {
          echo "acme: {environment: CLOUDFLARE_DNS_API_TOKEN=test}"
          echo "backup: {repository: 'rest:http://laptop:8000/home'}"
          echo "random:"
          echo "  alerts-topic: test-topic"
          echo "  sign-on-api-key: test-api-key-for-pocket-id"
          for name in backup-password sign-on-encryption-key sign-on-mealie sign-on-homebox sign-on-paperless; do
            echo "  $name: $(openssl rand -hex 32)"
          done
        } >secrets.yaml
        sops encrypt --age "$(age-keygen -y $out/age-key)" secrets.yaml >$out/secrets.yaml
      '';

  authority = pkgs.runCommand "test-authority" { nativeBuildInputs = [ pkgs.minica ]; } ''
    mkdir $out && cd $out
    minica --ca-key key.pem --ca-cert cert.pem --domains ntfy.sh
  '';

  machine =
    { lib, nodes, ... }:
    {
      imports = [
        sops-nix.nixosModules.sops
        ../services/base.nix
        ../services/alerts.nix
        ../services/backup.nix
      ];
      _module.args = {
        inherit home;
        machines = { inherit (nodes) nas server; };
      };
      nixpkgs.hostPlatform = "x86_64-linux";
      virtualisation = {
        cores = 2;
        diskSize = 4096;
      };
      networking.hosts."192.168.1.1" = [ "ntfy.sh" ];

      sops = {
        defaultSopsFile = lib.mkForce "${secrets}/secrets.yaml";
        validateSopsFiles = false; # It doesn't exist yet when this is evaluated.
      };
      # Stands in for the check whether ../secrets.yaml is there.
      assertions = lib.mkForce [ ];
      system.activationScripts = {
        testKey = "install -D -m 600 ${secrets}/age-key /var/lib/sops-nix/key.txt";
        setupSecrets.deps = [ "testKey" ];
      };

      # NixOS signs a stand-in certificate with this until Let's Encrypt has sent the real one.
      security.pki.certificateFiles = [ "${authority}/cert.pem" ];
      systemd.tmpfiles.rules = [
        "d /var/lib/acme/.minica 0700 acme acme"
        "C /var/lib/acme/.minica/key.pem 0600 acme acme - ${authority}/key.pem"
        "C /var/lib/acme/.minica/cert.pem 0600 acme acme - ${authority}/cert.pem"
      ];
    };
in
{
  name = "everything";
  hostPkgs = pkgs;

  nodes = {
    server = { lib, ... }: {
      # The date of its packages. This one is always fresh; the nas's is always old.
      system.nixos.versionSuffix = lib.mkOverride 10 ".20991231.test";
      imports = [
        machine
        ../services/dns.nix
        ../services/start-page.nix
        ../services/sign-on.nix
        ../services/monitoring.nix
        ../apps/mealie.nix
      ];
      virtualisation.memorySize = 2048;
    };

    nas = { lib, ... }: {
      system.nixos.versionSuffix = lib.mkOverride 10 ".20200101.test";
      imports = [
        machine
        ../services/tailscale.nix
        ../apps/homebox.nix
        ../apps/paperless.nix
        ../apps/pdf-tools.nix
        ../apps/image-tools.nix
      ];
      virtualisation.memorySize = 3072;
      networking.nameservers = [ home.addresses.server ];
    };

    laptop = {
      environment.systemPackages = [ pkgs.dig ];
      networking = {
        firewall.allowedTCPPorts = [
          443
          8000
        ];
        nameservers = [ home.addresses.server ];
      };
      security.pki.certificateFiles = [ "${authority}/cert.pem" ];
      services.restic.server = {
        enable = true;
        extraFlags = [ "--no-auth" ];
      };
      # Keeps what is sent to it in /tmp/alerts.
      systemd.services.ntfy = {
        wantedBy = [ "multi-user.target" ];
        script = ''
          exec ${pkgs.python3}/bin/python3 ${pkgs.writeText "ntfy.py" ''
            import ssl
            from http.server import BaseHTTPRequestHandler, HTTPServer

            class Handler(BaseHTTPRequestHandler):
                def do_POST(self):
                    body = self.rfile.read(int(self.headers["Content-Length"])).decode()
                    with open("/tmp/alerts", "a") as alerts:
                        alerts.write(f"{self.path} {self.headers['Title']}: {body}\n")
                    self.send_response(200)
                    self.send_header("Content-Length", "0")
                    self.end_headers()

            server = HTTPServer(("", 443), Handler)
            context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
            context.load_cert_chain("${authority}/ntfy.sh/cert.pem", "${authority}/ntfy.sh/key.pem")
            server.socket = context.wrap_socket(server.socket, server_side=True)
            server.serve_forever()
          ''}
        '';
      };
    };
  };

  testScript = ''
    DNS = "${home.addresses.server}"
    MACHINES = {
        server: ("${home.addresses.server}", ["start", "id", "monitor", "recipes"]),
        nas: ("${home.addresses.nas}", ["homebox", "documents", "pdf", "images"]),
    }

    start_all()
    for machine in MACHINES:
        machine.wait_for_unit("multi-user.target")

    with subtest("DNS knows the apps of both machines, and every page opens"):
        for address, names in MACHINES.values():
            for name in names:
                laptop.wait_until_succeeds(f"dig +short @{DNS} {name}.home.test | grep -Fx {address}", timeout=120)
                laptop.wait_until_succeeds(f"curl -fsSL -o /dev/null https://{name}.home.test", timeout=240)

    with subtest("the start page has the apps of both machines"):
        page = laptop.succeed("curl -fsS https://start.home.test/api/services")
        for name in ["id", "monitor", "recipes", "homebox", "documents", "pdf", "images"]:
            assert f"https://{name}.home.test" in page, f"no link to {name}: {page}"

    with subtest("apps on both machines can be signed in to with a passkey"):
        server.wait_for_unit("sign-on-clients.service")
        for client in ["mealie", "homebox", "paperless"]:
            server.succeed(f"curl -fsS -H 'X-API-Key: test-api-key-for-pocket-id' http://127.0.0.1:1411/api/oidc/clients/{client}")
        # Homebox sends people on to Pocket ID only if it found it when it started.
        laptop.wait_until_succeeds(
            "curl -fsS -o /dev/null -w '%{redirect_url}' https://homebox.home.test/api/v1/users/login/oidc | grep '^https://id.home.test/'",
            timeout=240,
        )

    with subtest("only what should can be reached"):
        for machine, expected in [(server, ["22", "53", "80", "443"]), (nas, ["22", "80", "443"])]:
            ports = machine.succeed("ss -tlnH | awk '{print $4}' | grep -vE '^(127\\.|\\[::1\\]|.*%tailscale0)' | sed 's/.*://' | sort -un").split()
            assert ports == expected, f"listening on the network: {ports}"

    with subtest("your phone hears of a failed service, once"):
        nas.execute("systemd-run --unit=broken --wait false")
        laptop.wait_until_succeeds("grep -Fx '/test-topic Problem on nas: broken.service failed.' /tmp/alerts", timeout=60)
        # The virtual disks have no health data, so smartd has failed since the start.
        laptop.wait_until_succeeds("grep -F 'Problem on nas: smartd.service failed.' /tmp/alerts", timeout=60)
        nas.fail("systemctl restart smartd")
        nas.wait_until_succeeds("systemctl show -p Result send-alert@smartd.service.service | grep start-limit-hit", timeout=30)
        laptop.succeed("test $(grep -c 'nas: smartd.service' /tmp/alerts) = 1")

    with subtest("your phone hears when a machine wasn't updated for long"):
        server.succeed("systemctl start update-reminder")
        nas.succeed("systemctl start update-reminder")
        laptop.wait_until_succeeds("grep -F 'nas: The packages are from 2020-01-01' /tmp/alerts", timeout=60)
        laptop.fail("grep -F 'server: The packages are from' /tmp/alerts")
        nas.succeed("systemctl list-timers update-reminder.timer | grep update-reminder")

    with subtest("a backup of both machines can be restored"):
        nas.succeed("echo precious >/var/lib/paperless/test-file")
        server.succeed("systemctl start restic-backups-home")
        nas.succeed("systemctl start restic-backups-home")
        for machine, folders in [(server, "beszel-hub mealie pocket-id"), (nas, "homebox paperless")]:
            copied = " ".join(machine.succeed("ls /var/lib/backup").split())
            assert copied == folders, f"copied: {copied}"
        for unit in ["homebox", "paperless-web", "paperless-scheduler", "paperless-task-queue"]:
            nas.wait_for_unit(f"{unit}.service")
        # As in docs/backup.md.
        nas.succeed("systemctl stop paperless-scheduler paperless-task-queue")
        nas.succeed("echo damaged >/var/lib/paperless/test-file")
        nas.succeed('restic-home restore latest:/var/lib/backup/paperless --host nas --target "$(realpath /var/lib/paperless)" --delete')
        nas.succeed("systemctl start paperless-scheduler paperless-task-queue")
        nas.succeed("grep -x precious /var/lib/paperless/test-file")
        nas.wait_for_unit("paperless-web.service")
  '';
}
