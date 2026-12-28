# The start page, https://start.<domain>: links to all your apps, on every machine.
# Homepage, https://gethomepage.dev
#
# Needs: about 150 MB of memory. Apps add their own link, with `tiles`.
{
  home,
  lib,
  machines,
  ...
}:
let
  name = "start.${home.domain}";
  tiles = lib.mergeAttrsList (map (machine: machine.tiles) (lib.attrValues machines));
in
{
  services.homepage-dashboard = {
    enable = true;
    listenPort = 8082;
    allowedHosts = name;
    settings = {
      title = "Home";
      hideVersion = true;
    };
    services = [ { Apps = lib.mapAttrsToList (title: tile: { ${title} = tile; }) tiles; } ];
  };

  systemd.services.homepage-dashboard = {
    environment.HOSTNAME = "127.0.0.1"; # listen only on this machine, for Caddy
    serviceConfig.MemoryMax = "512M";
  };

  services.caddy.virtualHosts.${name}.extraConfig = "reverse_proxy 127.0.0.1:8082";
}
