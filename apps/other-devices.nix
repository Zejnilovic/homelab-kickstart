# Names, HTTPS and links for things that don't run on your NixOS machines, such as Home
# Assistant, a NAS or a printer.
#
# Fill in `devices`, then switch this file on. Some devices refuse pages passed on by another
# machine until you allow it there: docs/other-devices.md.
{ home, lib, ... }:
let
  devices = {
    # This one becomes https://ha.<domain>:
    # ha = {
    #   address = "192.168.1.20:8123";
    #   title = "Smart home";
    #   icon = "mdi-home-lightbulb-outline";
    #   description = "Lights, heating and devices";
    # };
  };
in
{
  services.caddy.virtualHosts = lib.mapAttrs' (
    name: device:
    lib.nameValuePair "${name}.${home.domain}" { extraConfig = "reverse_proxy ${device.address}"; }
  ) devices;

  tiles = lib.mapAttrs' (
    name: device:
    lib.nameValuePair device.title {
      href = "https://${name}.${home.domain}";
      inherit (device) icon description;
    }
  ) devices;
}
