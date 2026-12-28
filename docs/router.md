# Your router

The server needs an address that never changes, or nobody finds it.

## Give the server a fixed address

Log in to your router's web page, usually at `http://192.168.1.1` or the address on its label. Look for a list of devices, or for *DHCP reservation*, *static lease* or *address reservation*. Find the server, which is called `nixos` right after installing, and tell the router to always give it the same address.

| Router | Where |
|---|---|
| FRITZ!Box | Home Network → Network → pencil next to the device → *Always assign this network device the same IPv4 address* |
| Others | Search the web for the model and "DHCP reservation" |

Then restart the server and check with `ip -4 address` that it has this address. It is the one that goes into `addresses` in `home.nix`.

**If your router can't do that**, set the address on the server itself. `nmtui` opens a menu for it: *Edit a connection* → the wired one → *IPv4 configuration: Manual*. Take an address at the end of the network, such as `192.168.1.250/24`, that no other device has. The router's address goes under both *Gateway* and *DNS servers*.

## Let the server come back after a power cut

This is in the server's own firmware settings (usually Del or F2 right after turning it on), not in the router. Look for *Restore on AC power loss*, *State after G3* or *After power failure*, and set it to *Power on* or *S0*.

## What not to do

Don't open ports (*port forwarding*, *exposed host*, *DMZ*) to the server. Nothing here needs it, and it would show your apps' login pages to the whole internet. For access from outside there is [Tailscale](tailscale.md).
