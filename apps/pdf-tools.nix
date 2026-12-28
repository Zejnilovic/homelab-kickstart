# BentoPDF: split, merge, compress, sign and convert PDF files, at https://pdf.<domain>.
# https://bentopdf.com
#
# It works inside your browser: your files aren't uploaded, not even to this machine. Your
# browser does load some of its larger parts from a public site (cdn.jsdelivr.net) when a
# tool needs them.
#
# Needs: nothing, as Caddy only hands out files. No sign-in and nothing to back up.
{ home, pkgs, ... }:
let
  name = "pdf.${home.domain}";
in
{
  services.caddy.virtualHosts.${name}.extraConfig = ''
    root * ${pkgs.bentopdf}
    encode
    try_files {path} {path}.html
    file_server
    # Converting office files doesn't work without these two.
    header Cross-Origin-Opener-Policy same-origin
    header Cross-Origin-Embedder-Policy credentialless
  '';
  tiles."PDF tools" = {
    href = "https://${name}";
    icon = "mdi-file-pdf-box";
    description = "Merge, split and edit PDF files";
  };
}
