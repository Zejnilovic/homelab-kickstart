# MAZANOKE: make pictures smaller or convert them, at https://images.<domain>.
# https://github.com/civilblur/mazanoke
#
# It works inside your browser: your pictures aren't uploaded, not even to this machine.
#
# Needs: nothing, as Caddy only hands out files. No sign-in and nothing to back up.
{ home, pkgs, ... }:
let
  name = "images.${home.domain}";

  # It isn't in NixOS's packages, so it stays on this version until you change it here. Clear
  # `hash`, build, and put in the one that the error message shows.
  mazanoke = pkgs.fetchFromGitHub {
    owner = "civilblur";
    repo = "mazanoke";
    tag = "v1.1.7";
    hash = "sha256-3w3iJvLyykbzuw+rpoGPpv7doYN+jecENg85VgYS5Fw=";
  };
in
{
  services.caddy.virtualHosts.${name}.extraConfig = ''
    root * ${mazanoke}
    encode
    file_server
    # Browsers refuse to send anything from this page to another site.
    header Content-Security-Policy "default-src 'self'; script-src 'self' blob: 'unsafe-inline' 'unsafe-eval'; worker-src 'self' blob:; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; font-src 'self' data:; connect-src 'self' data: blob:"
  '';
  tiles."Image tools" = {
    href = "https://${name}";
    icon = "mdi-image-multiple-outline";
    description = "Shrink or convert pictures";
  };
}
