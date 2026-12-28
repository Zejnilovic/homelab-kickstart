# Your apps when you aren't at home

`services/tailscale.nix`, with [Tailscale](https://tailscale.com). It connects your own devices to each other over the internet, encrypted. Others don't even see that there is something. Free for a household, but it needs an account.

## Set it up

1. Remove the `#` in front of `../../services/tailscale.nix` in the machine's `default.nix`, then:
   ```bash
   nix run .#apply
   ```
2. Join, once per machine, with the server's address in the first option. Open the link it prints, and sign in. A warning about *IP forwarding* is expected:
   ```bash
   sudo tailscale up --advertise-routes=192.168.1.10/32 --accept-dns=false --netfilter-mode=off
   ```
3. On [Tailscale's page for your machines](https://login.tailscale.com/admin/machines), in the server's ⋯ menu:
   - **Disable key expiry**, or it drops out after some months.
   - **Edit route settings**, and approve the address.
4. On [its page for DNS](https://login.tailscale.com/admin/dns): **Add nameserver → Custom**. Enter the server's Tailscale address, which starts with `100.`, turn on **Restrict to domain**, and enter your domain, or `home.arpa`.
5. Install Tailscale on your phone and laptop, and sign in to the same account.

Try it with the phone's Wi-Fi off.

## Good to know

- Your devices reach this server, not the rest of your home network.
- At home you don't need it. While it is on, a device reaches the server through Tailscale even at home. If something odd happens there, turn it off first.
- Everyone in your Tailscale network can open the apps' login pages, and try SSH. Add only people you'd let into your Wi-Fi.
- After installing the server again, repeat steps 2 to 4, and remove the old entry.
