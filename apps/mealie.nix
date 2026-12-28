# Mealie: recipes, meal plans and shopping lists, at https://recipes.<domain>
# https://docs.mealie.io
#
# First sign-in: changeme@example.com with the password MyPassword. Everyone knows it, so
# change both at once.
#
# Needs: about 300 MB of memory. This file is also the example for adding your own app:
# docs/add-an-app.md.
{
  config,
  home,
  lib,
  signOn,
  ...
}:
let
  name = "recipes.${home.domain}";
in
{
  config = lib.mkMerge [
    {
      # The app itself. It listens only on this machine.
      services.mealie = {
        enable = true;
        listenAddress = "127.0.0.1";
        port = 9000;
        settings.BASE_URL = "https://${name}";
      };
      # An app that runs wild must not take the house's DNS down with it.
      systemd.services.mealie.serviceConfig.MemoryMax = "1G";

      # Its name, its link on the start page, and its folder for the backup.
      services.caddy.virtualHosts.${name}.extraConfig = "reverse_proxy 127.0.0.1:9000";
      tiles.Recipes = {
        href = "https://${name}";
        icon = "mdi-silverware-fork-knife";
        description = "Meal plans and shopping lists";
      };
      backup.mealie = [ "mealie" ];
    }

    # Signing in with a passkey, if services/sign-on.nix is switched on.
    (lib.mkIf signOn.enabled {
      signOn.clients.mealie = {
        name = "Recipes";
        callbackURLs = [ "https://${name}/login" ];
      };
      sops = {
        secrets."random/sign-on-mealie" = { };
        templates."mealie.env".content = ''
          OIDC_CLIENT_SECRET=${config.sops.placeholder."random/sign-on-mealie"}
        '';
      };
      services.mealie = {
        settings = {
          OIDC_AUTH_ENABLED = "true";
          OIDC_PROVIDER_NAME = "passkey";
          OIDC_CONFIGURATION_URL = "${signOn.url}/.well-known/openid-configuration";
          OIDC_CLIENT_ID = "mealie";
        };
        credentialsFile = config.sops.templates."mealie.env".path;
      };
    })
  ];
}
