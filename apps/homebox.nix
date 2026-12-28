# Homebox: what you own and where it is, with receipts, manuals and warranties, at
# https://homebox.<domain>. https://homebox.software
#
# First sign-in: register an account on its page. When everyone has one, set
# HBOX_OPTIONS_ALLOW_REGISTRATION below to "false".
#
# Needs: about 100 MB of memory.
{
  config,
  home,
  lib,
  pkgs,
  signOn,
  ...
}:
let
  name = "homebox.${home.domain}";
in
{
  config = lib.mkMerge [
    {
      services.homebox = {
        enable = true;
        settings = {
          HBOX_WEB_HOST = "127.0.0.1";
          HBOX_WEB_PORT = "7745";
          HBOX_OPTIONS_ALLOW_REGISTRATION = "true";
          HBOX_OPTIONS_TRUST_PROXY = "true";
        };
      };
      systemd.services.homebox.serviceConfig.MemoryMax = "512M";

      services.caddy.virtualHosts.${name}.extraConfig = "reverse_proxy 127.0.0.1:7745";
      tiles.Inventory = {
        href = "https://${name}";
        icon = "mdi-package-variant-closed";
        description = "What we own and where it is";
      };
      backup.homebox = [ "homebox" ];
    }

    # Signing in with a passkey, if services/sign-on.nix is switched on.
    (lib.mkIf signOn.enabled {
      signOn.clients.homebox = {
        name = "Homebox";
        callbackURLs = [ "https://${name}/api/v1/users/login/oidc/callback" ];
      };
      sops.secrets."random/sign-on-homebox" = { };
      services.homebox = {
        settings = {
          HBOX_OIDC_ENABLED = "true";
          HBOX_OIDC_BUTTON_TEXT = "Sign in with passkey";
          HBOX_OIDC_ISSUER_URL = signOn.url;
          HBOX_OIDC_CLIENT_ID = "homebox";
          HBOX_OIDC_VERIFY_EMAIL = "true";
        };
        secrets.HBOX_OIDC_CLIENT_SECRET = config.sops.secrets."random/sign-on-homebox".path;
      };
      # Homebox looks for Pocket ID only when it starts. If it isn't there, the passkey button
      # doesn't work until Homebox restarts. So it waits, for up to three minutes.
      systemd.services.homebox = {
        preStart = ''
          ${lib.getExe pkgs.curl} -sS --fail --max-time 5 --retry 60 --retry-delay 3 --retry-all-errors \
            --retry-max-time 180 -o /dev/null ${signOn.url}/.well-known/openid-configuration || true
        '';
        serviceConfig.TimeoutStartSec = 240;
      };
    })
  ];
}
