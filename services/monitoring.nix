# Charts of this machine's load, memory, disk and temperature, at https://monitor.<domain>.
# Beszel, https://beszel.dev
#
# Off by default: nice to have, not needed to run apps. For being told about problems,
# alerts.nix matters more.
#
# Needs: about 100 MB of memory. The first visitor becomes the admin, so open it right after
# switching it on: docs/monitoring.md.
{ home, pkgs, ... }:
let
  name = "monitor.${home.domain}";
in
{
  services.beszel = {
    hub = {
      enable = true;
      port = 8090;
      environment.APP_URL = "https://${name}";
    };
    # Collects the numbers. It listens only on this machine, for the hub.
    agent = {
      enable = true;
      environment = {
        LISTEN = "127.0.0.1:45876";
        KEY_FILE = "/run/beszel-agent-key/hub.pub";
      };
    };
  };

  services.caddy.virtualHosts.${name}.extraConfig = "reverse_proxy 127.0.0.1:8090";
  tiles.Monitoring = {
    href = "https://${name}";
    icon = "mdi-heart-pulse";
    description = "The server's load, memory and disk";
  };
  backup.beszel-hub = [ "beszel-hub" ];

  systemd.services = {
    beszel-hub.serviceConfig.MemoryMax = "256M";
    beszel-agent = {
      after = [ "beszel-agent-key.service" ];
      requires = [ "beszel-agent-key.service" ];
      serviceConfig.MemoryMax = "128M";
    };
    # The agent talks only to a hub whose key it knows. The hub makes its key when it first
    # starts, and this takes it from there.
    beszel-agent-key = {
      after = [ "beszel-hub.service" ];
      wants = [ "beszel-hub.service" ];
      path = [ pkgs.openssh ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        RuntimeDirectory = "beszel-agent-key";
      };
      script = ''
        key=/var/lib/private/beszel-hub/beszel_data/id_ed25519
        for _ in $(seq 30); do
          [ -s "$key" ] && break
          sleep 1
        done
        ssh-keygen -y -f "$key" >"$RUNTIME_DIRECTORY/hub.pub"
      '';
    };
  };
}
