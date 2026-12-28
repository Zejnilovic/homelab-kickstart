# One sign-in for all apps, with a passkey (fingerprint, face or PIN) instead of a password
# per app. Pocket ID, at https://id.<domain>. https://pocket-id.org
#
# Off by default. Worth it when several people use several apps. For one person, a password
# manager does the same with less to look after.
#
# Needs: a domain of your own (docs/https.md), because browsers allow passkeys only on pages
# whose certificate they trust; secrets (`nix run .#secrets`); about 100 MB of memory.
# Right after switching it on: docs/sign-on.md. The first visitor becomes the admin!
{
  config,
  home,
  lib,
  machines,
  pkgs,
  signOn,
  ...
}:
let
  # From all machines.
  clients = lib.mergeAttrsList (map (machine: machine.signOn.clients) (lib.attrValues machines));
  secret = name: config.sops.secrets."random/sign-on-${name}".path;
in
{
  assertions = [
    {
      assertion = home.domain != "home.arpa";
      message = "services/sign-on.nix needs a domain of your own in home.nix: docs/https.md.";
    }
  ];

  signOn.here = true;

  sops.secrets =
    lib.genAttrs [
      "random/sign-on-encryption-key"
      # Full access to Pocket ID. Only sign-on-clients, below, uses it.
      "random/sign-on-api-key"
    ] (_: { })
    // lib.mapAttrs' (id: _: lib.nameValuePair "random/sign-on-${id}" { }) clients;

  services.pocket-id = {
    enable = true;
    settings = {
      APP_URL = signOn.url;
      APP_NAME = "Home";
      HOST = "127.0.0.1";
      PORT = 1411;
      ACTORS_HOST = "127.0.0.1"; # a second, internal port
      TRUST_PROXY = true;
      ANALYTICS_DISABLED = true;
      # Settings come from here, not from its web page.
      UI_CONFIG_DISABLED = true;
      # Apps recognise people by their email address, and insist on a verified one. Only the
      # admin can set addresses, so they count as verified. Keep these two lines together: if
      # people could change their own address, they could take over someone's account.
      EMAILS_VERIFIED = true;
      ALLOW_OWN_ACCOUNT_EDIT = false;
      AUTO_CREATE_OIDC_CLIENT_SECRET = false;
    };
    credentials = {
      ENCRYPTION_KEY = secret "encryption-key";
      STATIC_API_KEY = secret "api-key";
    };
  };

  services.caddy.virtualHosts."id.${home.domain}".extraConfig = "reverse_proxy 127.0.0.1:1411";
  tiles.Sign-in = {
    href = signOn.url;
    icon = "mdi-key-variant";
    description = "Your account and passkeys";
  };
  backup.pocket-id = [ "pocket-id" ];

  systemd.services = {
    # After a power cut it takes its last run for a second Pocket ID, and refuses to start for
    # 90 seconds. So it tries for five minutes before it counts as failed.
    pocket-id = {
      startLimitBurst = 30;
      startLimitIntervalSec = 600;
      serviceConfig = {
        MemoryMax = "256M";
        RestartSec = lib.mkForce 10;
        RestartMode = "direct";
      };
    };

    # Tells Pocket ID about the apps. It adds what is missing and never changes what is there.
    sign-on-clients = {
      requires = [ "pocket-id.service" ];
      after = [ "pocket-id.service" ];
      wantedBy = [ "multi-user.target" ];
      path = [
        pkgs.curl
        pkgs.jq
      ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        DynamicUser = true;
        LoadCredential = [
          "api-key:${secret "api-key"}"
        ]
        ++ map (id: "client-${id}:${secret id}") (lib.attrNames clients);
      };
      # Secrets go through files, not arguments, which every user on the machine can see.
      script = ''
        api() {
          curl -sS --fail-with-body --max-time 10 -H 'Content-Type: application/json' \
            -H @<(printf 'X-API-Key: %s' "$(<"$CREDENTIALS_DIRECTORY/api-key")") \
            "''${@:2}" "http://127.0.0.1:1411/api/oidc/clients$1"
        }

        register() {
          api "/$1" -o /dev/null 2>/dev/null || api "" -o /dev/null --data "$2"
          if [ "$(api "/$1/secrets" | jq length)" = 0 ]; then
            jq -R '{secret: .}' "$CREDENTIALS_DIRECTORY/client-$1" | api "/$1/secrets" -o /dev/null --data @-
          fi
        }

        # All errors: while it still refuses to start, its port opens for a moment and closes.
        curl -sS --fail --retry 120 --retry-delay 1 --retry-all-errors -o /dev/null \
          http://127.0.0.1:1411/healthz

        ${lib.concatLines (
          lib.mapAttrsToList (
            id: client:
            "register ${id} ${
              lib.escapeShellArg (
                builtins.toJSON (
                  client
                  // {
                    inherit id;
                    pkceEnabled = true;
                    skipConsent = true; # your own apps: no "allow access?" page
                  }
                )
              )
            }"
          ) clients
        )}
      '';
    };
  };
}
