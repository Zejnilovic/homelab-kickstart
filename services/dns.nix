# DNS for the whole house: blocks ads and trackers, and knows the names of your apps.
#
# Good to know: once your router sends everyone here, nothing on the internet works while
# this machine is off. docs/dns.md says how to switch over and how to go back.
#
# Needs: about 200 MB of memory.
#
# AdGuard Home answers the house. It passes questions about your own names to Unbound, on
# this machine, and all others to Quad9, encrypted.
{
  config,
  home,
  lib,
  machines,
  ...
}:
let
  # Each name that Caddy serves on any machine, and that machine's address.
  names = lib.concatLists (
    lib.mapAttrsToList (
      machine: machineConfig:
      map (name: {
        inherit name;
        address = home.addresses.${machine} or "";
      }) (lib.attrNames machineConfig.services.caddy.virtualHosts)
    ) machines
  );
  allNames = map (entry: entry.name) names;
  duplicates = lib.unique (lib.filter (name: lib.count (other: other == name) allNames > 1) allNames);
in
{
  assertions = [
    {
      assertion = duplicates == [ ];
      message = "More than one machine serves ${lib.concatStringsSep ", " duplicates}. Import each app on only one machine.";
    }
  ];

  networking.firewall = {
    allowedTCPPorts = [ 53 ];
    allowedUDPPorts = [ 53 ];
  };

  services.unbound = {
    enable = true;
    checkconf = true; # a mistake below stops the build, not your DNS
    settings.server = {
      interface = [ "127.0.0.1@5335" ];
      # Other names under your domain are looked up on the internet as usual.
      local-zone = [
        "${home.domain}. ${if home.domain == "home.arpa" then "static" else "transparent"}"
      ];
      # The inner quotes are needed.
      local-data = map (entry: ''"${entry.name}. A ${entry.address}"'') names;
    };
  };

  services.adguardhome = {
    enable = true;
    # Its web page only shows things: changes made there are lost at the next restart.
    # Make them here.
    mutableSettings = false;
    settings = {
      # Not open to the network, as it has no password: docs/dns.md says how to look at it.
      http.address = "127.0.0.1:3000";
      dns = {
        bind_hosts = [ "0.0.0.0" ];
        upstream_dns = [
          "[/${home.domain}/]127.0.0.1:5335"
          "https://dns.quad9.net/dns-query"
        ];
        # Asked only when Quad9 fails.
        fallback_dns = [ "https://1.1.1.1/dns-query" ];
        # Finds the address of dns.quad9.net itself.
        bootstrap_dns = [
          "9.9.9.9"
          "149.112.112.112"
        ];
        # The default allows 20 questions a second for the whole house together, and
        # silently drops the rest.
        ratelimit = 0;
      };
      # It remembers which device looked up what, to find out what was blocked.
      querylog.interval = "168h"; # 7 days
      # What to block. More lists: https://adguardteam.github.io/HostlistsRegistry/
      filters = [
        {
          enabled = true;
          name = "AdGuard DNS filter";
          url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt";
        }
      ];
      # Names to let through although a list blocks them.
      user_rules = [
        # "@@||example.com^"
      ];
    };
  };

  systemd.services = {
    # AdGuard Home remembers for a while that a name doesn't exist. A restart makes it
    # forget that when you add an app.
    adguardhome.restartTriggers = [ config.services.unbound.settings.server.local-data ];
    # If memory runs out, something else has to go first.
    adguardhome.serviceConfig.OOMScoreAdjust = -900;
    unbound.serviceConfig.OOMScoreAdjust = -900;
  };
}
