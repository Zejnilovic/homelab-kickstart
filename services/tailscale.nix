# Reach your apps when you aren't at home, on your own devices only, without opening anything
# to the internet. Tailscale, https://tailscale.com
#
# Needs: a Tailscale account, free for a household, and a few steps by hand:
# docs/tailscale.md. Import it on every machine with apps you want to reach.
{ config, home, ... }:
{
  services.tailscale = {
    enable = true;
    openFirewall = true; # for direct connections, which are faster than through a relay
    extraSetFlags = [
      # This machine keeps its address from home when you are away, so the apps' names work
      # in both places. The rest of your home network stays out of reach.
      "--advertise-routes=${home.addresses.${config.networking.hostName}}/32"
      # It uses the house's DNS, not Tailscale's.
      "--accept-dns=false"
      # The firewall decides what is open, for Tailscale too.
      "--netfilter-mode=off"
    ];
  };
}
