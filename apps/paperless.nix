# Paperless-ngx: scanned letters, bills and contracts, searchable by their text, at
# https://documents.<domain>. https://docs.paperless-ngx.com
#
# First sign-in: create an account on its page, right after switching it on. The first one
# becomes the admin, who can see every document.
#
# Needs: about 1 GB of memory, and up to 3 GB while it reads a large scan. These are papers
# you can't replace: switch on services/backup.nix first.
{
  config,
  home,
  lib,
  signOn,
  ...
}:
let
  name = "documents.${home.domain}";

  # The languages of your papers, by their code in
  # https://tesseract-ocr.github.io/tessdoc/Data-Files-in-different-versions.html
  languages = [ "eng" ];
in
{
  config = lib.mkMerge [
    {
      services.paperless = {
        enable = true;
        domain = name;
        settings.PAPERLESS_OCR_LANGUAGE = lib.concatStringsSep "+" languages;
        # Installs all languages. With only some, the machine would have to compile Paperless.
        tesseractLanguages = null;
      };
      # One limit for all its services together.
      systemd.slices.system-paperless.sliceConfig.MemoryMax = "3G";

      services.caddy.virtualHosts.${name}.extraConfig = "reverse_proxy 127.0.0.1:28981";
      tiles.Documents = {
        href = "https://${name}";
        icon = "mdi-file-document-multiple-outline";
        description = "Letters, bills and contracts";
      };
      # Its other services stop and start together with the scheduler.
      backup.paperless = [
        "paperless-scheduler"
        "paperless-task-queue"
      ];
    }

    # Signing in with a passkey, if services/sign-on.nix is switched on.
    (lib.mkIf signOn.enabled {
      signOn.clients.paperless = {
        name = "Documents";
        callbackURLs = [ "https://${name}/accounts/oidc/pocket-id/login/callback/" ];
      };
      sops = {
        secrets."random/sign-on-paperless" = { };
        # Paperless takes all of this as one setting, the secret included.
        templates."paperless.env" = {
          owner = config.services.paperless.user;
          content = "PAPERLESS_SOCIALACCOUNT_PROVIDERS='${
            builtins.toJSON {
              openid_connect = {
                SCOPE = [
                  "openid"
                  "profile"
                  "email"
                ];
                OAUTH_PKCE_ENABLED = true;
                APPS = [
                  {
                    provider_id = "pocket-id";
                    name = "passkey";
                    client_id = "paperless";
                    secret = config.sops.placeholder."random/sign-on-paperless";
                    settings.server_url = signOn.url;
                  }
                ];
              };
            }
          }'\n";
        };
      };
      services.paperless = {
        environmentFile = config.sops.templates."paperless.env".path;
        settings.PAPERLESS_APPS = "allauth.socialaccount.providers.openid_connect";
      };
    })
  ];
}
