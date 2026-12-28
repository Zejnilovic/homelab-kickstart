# Backups

`services/backup.nix`. Switch it on before an app holds something you'd miss.

Every night at 03:30, the apps stop for a few seconds while their data is copied, and start again. Then [restic](https://restic.net) encrypts the copy and sends it to a place of your choice. It keeps 7 daily, 4 weekly and 12 monthly versions.

It backs up the apps' data. The server itself needs no backup: it is described in this repo, which is on GitHub.

## 1. Choose where they go

| Place | What to enter as `backup/repository` | |
|---|---|---|
| A USB disk on the server | `/mnt/usb/backup` | Easiest. Doesn't help if a fire, a burglar or a power surge takes both |
| A NAS or another computer, with restic's [rest-server](https://github.com/restic/rest-server) | `rest:http://user:password@192.168.1.20:8000/home` | Better. Runs in Docker on most NAS devices |
| Storage on the internet | [restic's list](https://restic.readthedocs.io/en/stable/030_preparing_a_new_repo.html) | Safe from everything at home. Some need more settings: `environmentFile` in [NixOS's options](https://search.nixos.org/options?query=services.restic.backups) |

It is encrypted before it leaves the server, so the place can't read it. The best answer is two places, one of them not at home.

**For a USB disk**, first make the server mount it at every start. Find its `UUID` and type with `lsblk -f`, then add this to `machines/server/default.nix`:

```nix
fileSystems."/mnt/usb" = {
  device = "/dev/disk/by-uuid/PUT-THE-UUID-HERE";
  fsType = "ext4";
  options = [ "nofail" ]; # start even if it isn't plugged in
};
# Without the disk, the backup fails, and alerts tell you. Otherwise it would quietly go to
# the server's own disk.
systemd.services.restic-backups-home.unitConfig.RequiresMountsFor = "/mnt/usb";
```

## 2. Switch it on

1. Remove the `#` in front of `../../services/backup.nix` in `machines/server/default.nix`, on every machine that has apps.
2. ```bash
   nix run .#secrets
   ```
   It asks for the place, and makes up the password.
3. **Save the key in your password manager**, if you haven't yet: [secrets.md](secrets.md#the-key). It protects the backup's password. Without it, nobody can read the backups.
4. ```bash
   nix run .#apply
   ```
5. Make the first backup. It prints nothing if it worked:
   ```bash
   sudo systemctl start restic-backups-home
   ```

Switch on [alerts](alerts.md) as well, or you won't know when it stops working.

## 3. Check that you can get your data back

Do this once now, and then every few months. A backup that nobody has tested is only a hope.

```bash
sudo restic-home snapshots
```

The newest should be from last night. This brings back everything into a folder of its own, without touching the apps:

```bash
sudo restic-home restore latest --host "$(hostname)" --target /root/restore-test
```

Look around in it with `sudo ls -R /root/restore-test | less`, then remove it with `sudo rm -r /root/restore-test`.

## Get an app's data back

This replaces the app's data with the backup's. **What was added since is lost.** The example is Mealie.

1. Stop the app:
   ```bash
   sudo systemctl stop mealie
   ```
2. Bring back its folder:
   ```bash
   sudo sh -c 'restic-home restore latest:/var/lib/backup/mealie --host "$(hostname)" --target "$(realpath /var/lib/mealie)" --delete'
   ```
3. Start it again:
   ```bash
   sudo systemctl start mealie
   ```

For an older version, use its ID from `restic-home snapshots` in place of `latest`.

| App | Folder | Services to stop and start |
|---|---|---|
| Mealie | `mealie` | `mealie` |
| Homebox | `homebox` | `homebox` |
| Paperless | `paperless` | `paperless-scheduler paperless-task-queue` |
| Pocket ID | `pocket-id` | `pocket-id` |
| Beszel | `beszel-hub` | `beszel-hub` |

## The server died

1. Install NixOS on the new machine, with the same login name, and give it the old one's address: steps 2 and 4 of the [quick start](../README.md#quick-start). Before `nix run .#apply server`, put your key back: [secrets.md](secrets.md#the-key).
2. Give each app its data back, as above. On another machine, the user numbers can differ, so also run this for Homebox, Paperless and Pocket ID before starting them:
   ```bash
   sudo chown -R homebox: /var/lib/homebox
   ```
3. Do this before you open the apps to others: until then they are empty, and the first visitor could become the admin.
