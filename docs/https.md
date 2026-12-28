# Your own domain and trusted certificates

`services/https.nix`. Does nothing until you change `domain` in `home.nix`.

With `home.arpa`, everything is encrypted, but browsers warn, because they can't check who made the certificate. With a domain of your own, Let's Encrypt makes one that they trust. Passkeys also need this.

Nothing becomes reachable from the internet. The names still work only at home, or through [Tailscale](tailscale.md). What does become public is that the domain exists and has a certificate for `*.your-domain`.

## Set it up

1. **Buy a domain**, about 10 € a year. Any seller will do, but its DNS has to be at a company that the certificate program can talk to: [the list](https://go-acme.github.io/lego/dns/). Cloudflare is free for this, and the steps below are for it. You can move only the DNS there, and keep the domain where you bought it.
2. **Make a token** that may change this domain's DNS, and nothing else. At Cloudflare: My Profile → API Tokens → Create Token → *Edit zone DNS* → under *Zone Resources*, only your domain.
3. **Change `home.nix`:**
   ```nix
   domain = "example.com";
   dnsProvider = "cloudflare";
   ```
   A part of a domain works too, such as `home.example.com`, if you use the domain for something else.
4. **Store the token.** This asks for it. For Cloudflare, enter `CLOUDFLARE_DNS_API_TOKEN=` followed by the token. For others, the list above says which name it wants:
   ```bash
   nix run .#secrets
   ```
5. ```bash
   nix run .#apply
   ```

After a minute or two, `https://start.example.com` opens without a warning. The names under `home.arpa` stop working.

## Later

The certificate lasts three months and renews itself. If that fails, [alerts](alerts.md) tell you weeks before it matters.

**Changing the domain** again: apps keep their data. Passkeys stop working, because they belong to the domain they were made for: everyone needs a new one.

## If it doesn't work

- **Still a warning:** see what the last try said:
  ```bash
  journalctl -u 'acme*' -n 40 --no-pager
  ```
  `Authentication error` or `Invalid access token` means the token: run `nix run .#secrets edit` and correct `acme` → `environment`. Then `nix run .#apply` and
  ```bash
  sudo systemctl restart 'acme-order-renew-*'
  ```
- **The site isn't found:** the device doesn't use your server's DNS: [dns.md](dns.md).
- **Too many tries:** Let's Encrypt has weekly limits. Wait, rather than trying over and over.
