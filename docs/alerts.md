# Alerts on your phone

`services/alerts.nix`. Tells you when something on the server fails: an app, the nightly backup, the certificate's renewal, a disk. It also reminds you when you haven't updated for two months.

It uses [ntfy](https://ntfy.sh), a free app without an account. The messages hold only the name of the machine, and that of the service or the age of the packages. For example: "Problem on server: restic-backups-home.service failed."

## Set it up

1. Remove the `#` in front of `../../services/alerts.nix` in `machines/server/default.nix`.
2. ```bash
   nix run .#secrets
   ```
   It makes up a *topic*, the name under which your messages are sent. Whoever knows it can read them, so treat it like a password.
3. ```bash
   nix run .#apply
   ```
4. Install **ntfy** on your phone, from the App Store, Google Play or F-Droid. In the app, choose **+** and enter the topic. This shows it, as `random` → `alerts-topic`:
   ```bash
   nix run .#secrets edit
   ```
5. Send yourself a message. It must say "test failed.":
   ```bash
   sudo systemctl start send-alert@test.service
   ```

## What to do when one arrives

Look at what the service said last, with the name from the message:

```bash
systemctl status mealie.service
```
```bash
journalctl -u mealie.service -n 50 --no-pager
```

It may be running again already: most services are restarted after a crash. Once is nothing to worry about. If it happens every day, copy the lines into a web search, or show them to an AI, after checking that they hold nothing private.

There is one message an hour for each service, however often it crashes. If one doesn't matter to you, add its name to `ignored` in `services/alerts.nix`.

`smartd.service failed` right after switching it on means that none of the disks reports its health, as is normal for many USB disks and virtual machines. Set `services.smartd.enable = lib.mkForce false;` in the machine's `default.nix` (its first line then has to be `{ lib, ... }:`).

## "The packages are from …. Time to update"

You haven't updated for two months, so known security holes may be open: [updates.md](updates.md). It looks every Saturday, and repeats the message until you have updated. For another number of days, change `maxAgeInDays` in `services/alerts.nix`.

**It still comes right after an update?** Then your NixOS release is probably no longer supported, and there is nothing new for it. [Move to the next one](updates.md#move-to-a-new-nixos-release).

This shows the age now:

```bash
sudo systemctl start update-reminder; journalctl -u update-reminder -n 5 --no-pager
```

## When the whole server is off

Then it can't send anything. Something else has to notice:

- **You.** If the house uses its DNS, you'll know within a minute.
- **Home Assistant**, if you have it on another device: add the integration *DNS IP*, with your start page's name as the host and your server's address as the resolver. Make an automation that notifies your phone when its sensor becomes *unavailable*.
- **A service on the internet**, such as [healthchecks.io](https://healthchecks.io): the server calls it every few minutes, and it writes to you when the calls stop.

Most freezes don't need you: a timer in the hardware restarts the server after a minute (`services/base.nix`). To see whether your machine has one, run this. It prints `/dev/watchdog0` if so:

```bash
ls /dev/watchdog0
```
