# Certificates that browsers trust, for a domain of your own: docs/https.md.
#
# It does nothing while `domain` in home.nix is home.arpa: then Caddy makes certificates
# itself, and browsers warn about them.
#
# Let's Encrypt wants proof that the domain is yours. The machine gives it by adding a DNS
# record at your DNS provider, so nothing here has to be reachable from the internet.
{
  config,
  home,
  lib,
  ...
}:
let
  ownDomain = home.domain != "home.arpa";
in
{
  # Every page of every app uses this one certificate.
  options.services.caddy.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule { config.useACMEHost = lib.mkIf ownDomain (lib.mkDefault home.domain); }
    );
  };

  config = lib.mkIf (ownDomain && config.services.caddy.enable) {
    sops.secrets."acme/environment" = { };

    security.acme = {
      acceptTerms = true; # https://letsencrypt.org/repository/
      certs.${home.domain} = {
        domain = "*.${home.domain}";
        inherit (home) dnsProvider;
        environmentFile = config.sops.secrets."acme/environment".path;
        # Not your own DNS server, which answers for the domain itself.
        dnsResolver = "9.9.9.9:53";
        inherit (config.services.caddy) group;
      };
    };
  };
}
