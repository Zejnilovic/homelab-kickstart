# Charts of the server

`services/monitoring.nix`, with [Beszel](https://beszel.dev). Off by default.

Shows load, memory, disk space, temperature and services over the last hours and weeks. Handy for "why was it slow last night?" and "do I need more memory?". To be told about problems, [alerts](alerts.md) matter more.

## Set it up

1. Remove the `#` in front of `../../services/monitoring.nix` in the machine's `default.nix`, then:
   ```bash
   nix run .#apply
   ```
2. **At once**, open `https://monitor.home.arpa`, with your own domain if you have one, and create an account: the first visitor becomes the admin.
3. **Add System:** any name, host `127.0.0.1`, port `45876`. Skip the key and the install command: this machine's part is ready.

It can warn you too, for example when the disk is nearly full: the bell next to the machine, and *Settings → Notifications* for where to send it. For ntfy, the address is `ntfy://ntfy.sh/YOUR-TOPIC`.

## Good to know

- It watches only the machine it runs on. For others, Beszel's page has the instructions, under *Add System*; Docker on a NAS is the easy case.
- Its accounts and settings are in `/var/lib/beszel-hub`, and in your backups.
