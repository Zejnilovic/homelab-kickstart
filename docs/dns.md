# DNS and ad blocking

`services/dns.nix`. On from the start.

DNS turns names into addresses. Your server does it for the house, for two reasons: it answers "doesn't exist" for ad and tracking servers, and it knows the names of your apps, such as `recipes.home.arpa`, which nobody else does.

**The price:** devices that use it have no internet while the server is off. So start with one device.

## Use it on one device first

Set its DNS server to your server's address, and remove any other:

| Device | Where |
|---|---|
| Mac | System Settings → Wi-Fi or Network → Details → DNS |
| Windows | Settings → Network & internet → your connection → DNS server assignment → Edit → Manual, IPv4 |
| iPhone, iPad | Settings → Wi-Fi → ⓘ → Configure DNS → Manual |
| Android | Long-press the Wi-Fi network → Modify → Advanced → IP settings: Static |

To go back, set it to automatic again.

## Use it for the whole house

When it has worked for some days:

1. Write down what the router has now, or take a photo.
2. In the router, look for the DNS server that it **gives to devices**, usually in the DHCP settings. Enter only your server's address. A second one isn't a spare: devices use both at random, and then ads and missing names come and go.
3. Turn Wi-Fi off and on on each device, or wait up to a day.

On a FRITZ!Box: Home Network → Network → Network Settings → IPv4 settings → *Local DNS server*.

**If your router can't do that**, it may let you change the DNS server it asks itself, in its internet settings. That works for ad blocking. Many routers then hide the names of your apps, as a protection against *DNS rebinding*; allow your domain there. Otherwise, set DNS on each device.

## Go back

Put this where the others at home find it:

> **The internet doesn't work?** Check whether the server is on, and wait five minutes: it restarts by itself. If it stays off, log in to the router and set the DNS server back to automatic (or what the photo shows). Then turn Wi-Fi off and on.

## See what is blocked

AdGuard Home has a web page with the latest lookups. It has no password, so it isn't open to the network. This makes it reachable on your laptop, at `http://localhost:3000`, until you press Ctrl+C:

```bash
ssh -N -L 3000:127.0.0.1:3000 YOUR-USER@192.168.1.10
```

It shows who looked up what in the last 7 days. The people at home should know that. To keep less, change `querylog` in `services/dns.nix`.

Changes on that page are lost at the next restart. Make them in `services/dns.nix`:

- **A site is blocked that shouldn't be:** add `"@@||example.com^"` to `user_rules`.
- **More blocking:** add another list to `filters`. More lists also break more sites.

## If it doesn't work

- **No names at all:** on the server, `systemctl status adguardhome unbound`. The last lines say what is wrong.
- **The internet works, but not your apps' names:** the device asks another DNS server. Browsers can have their own: turn off *secure DNS* or *DNS over HTTPS* in the browser's settings. On Android, turn off *Private DNS*. A VPN has its own DNS too.
- **A name was added just now:** devices remember for a while that it didn't exist. Turn Wi-Fi off and on.
