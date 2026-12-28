# Secrets

Some parts need a password or a token, for example to change your domain's DNS. Those must not be in the files as plain text: every user of the server could read them, and git never forgets.

So they are in one file, `secrets.yaml`, encrypted. It is in git with everything else.

You need none for the quick start. The files in `services/` say at their top when they need one.

## How it works

Three programs, each with a small job:

| | |
|---|---|
| [age](https://age-encryption.org) | Encrypts. It works with a pair: the *public* key can only encrypt, the *private* key can decrypt. When these pages say "the key", they mean the private one |
| [sops](https://getsops.io) | Encrypts the values in `secrets.yaml` with age, and leaves the names readable. So git shows *which* secret changed, but not to what |
| [sops-nix](https://github.com/Mic92/sops-nix) | Decrypts them when the server starts, and puts each into a file of its own in `/run/secrets`. That is in memory, never on the disk, and only root or the app that needs it can read it |

```mermaid
flowchart LR
  K["The key<br>/var/lib/sops-nix/key.txt<br>on the server, and in your password manager"]
  S["secrets.yaml<br>encrypted, in git"]
  R["/run/secrets/...<br>one file each, in memory"]
  A["The app"]
  K --> D(("sops-nix<br>decrypts at start"))
  S --> D
  D --> R --> A
```

You don't have to use these programs yourself. `nix run .#secrets` does it for you, on the server.

## Add what is missing

```bash
nix run .#secrets
```

It looks at what is switched on, makes up the passwords that only machines use (their names start with `random/`), and asks you for the rest. What is there already stays as it is. Then:

```bash
nix run .#apply
```

## Look at them or change them

```bash
nix run .#secrets edit
```

It opens them in an editor. In nano, Ctrl+O and Enter save, Ctrl+X closes. Then:

```bash
nix run .#apply
```
```bash
sudo reboot
```

The restart is needed because apps read their secrets only when they start. If you know which app it is, `sudo systemctl restart <app>` does it too, without the house losing DNS for a minute.

Leave these two as they are, because existing data depends on them:

- `random` → `backup-password`: with another one, the existing backups can't be opened.
- `random` → `sign-on-encryption-key`: with another one, Pocket ID can't read its own data.

## The key

It is in `/var/lib/sops-nix/key.txt` on the server. `nix run .#secrets` made it the first time you ran it. It isn't in git, and it isn't in the backups either, so **save it in your password manager**. This shows it:

```bash
sudo cat /var/lib/sops-nix/key.txt
```

It has three lines. The one that starts with `AGE-SECRET-KEY-` is the key itself.

**To put it on another machine**, a second one or a replacement, type this there. Paste the three lines, press Enter, then Ctrl+D:

```bash
sudo sh -c 'umask 077; mkdir -p /var/lib/sops-nix; cat > /var/lib/sops-nix/key.txt'
```

All your machines share the one key and the one file. It is simple, and it means that whoever has full control of one machine can read the secrets of all. If you want to separate them, sops-nix can use [a key and a file for each machine](https://github.com/Mic92/sops-nix#usage-example).

## You lost the key

As long as the server runs, you haven't: the key is on it. Save it now.

If it is gone from the server **and** you didn't save it, nobody can bring it back, and `secrets.yaml` is useless. Then:

1. Remove the file, and make new secrets. You'll need new tokens from the places where you got the old ones:
   ```bash
   git rm --cached secrets.yaml; mv secrets.yaml secrets-lost.yaml.txt
   ```
   ```bash
   nix run .#secrets
   ```
2. The old backups can't be read any more. Enter a new place for `backup/repository`, such as `/mnt/usb/backup-2`, and make a backup at once.
3. If you use Pocket ID, it has to start over: everyone needs a new account and passkey there. The apps' own passwords still work.

## Someone may have seen the key

For example, it was in a screenshot, in a chat with an AI, or on a server that somebody broke into. Changing the key alone is **not enough**: whoever has the old key and a copy of the repo can still read every older version of `secrets.yaml`, in git's history. So the secrets themselves have to change too.

1. **Make a new key**, on the server:
   ```bash
   nix run .#secrets new-key
   ```
2. **Save the new one** in your password manager, as above. If you have more machines, put it on each of them.
3. **Get new tokens** where you got the old ones, such as your DNS provider, and **cancel the old ones there**. That is what really locks the other person out. Enter the new ones with `nix run .#secrets edit`.
4. **Replace the made-up ones.** In the same editor, delete the lines under `random:` except `backup-password` and `sign-on-encryption-key`. If you use Pocket ID, also delete the apps in its web page, under *OIDC Clients*, or it keeps their old secrets. It adds them again by itself. Then make new ones and put them to use:
   ```bash
   nix run .#secrets
   ```
   ```bash
   nix run .#apply
   ```
   ```bash
   sudo reboot
   ```
   For alerts, enter the new `alerts-topic` in the ntfy app.
5. **Backups:** the old password still opens the old backups. If others can get at the place where they are, start a new one. Change `backup-password` *and* `backup/repository` in the editor, apply, and make a backup. Delete the old place when the new one has a few weeks in it.
6. **Commit and push**, on the server. When everything works, remove the old key:
   ```bash
   sudo rm /var/lib/sops-nix/key.txt.old
   ```

**If only one password or token got out**, for example because it was in a `.nix` file, then only that one has to change: cancel it where you got it, and enter a new one. Deleting the line from the file isn't enough, as it stays in git's history.

## Can the repo be public, then?

The values in `secrets.yaml` would still be safe, as long as the key is. But keep it private: the names of the secrets, your addresses, your login name and the list of what you run would help someone who wants in. And one careless commit would be public at once.
