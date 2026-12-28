# Undo

Every `nix run .#apply` keeps the version before. Going back takes seconds and touches no data.

## Go back one version

```bash
sudo nixos-rebuild switch --rollback
```

Then also undo the change in the files, or the next `nix run .#apply` brings it back. `git diff` shows what you changed since the last commit, and `git restore FILE` throws away your changes to a file. For something already committed: `git revert HEAD`.

## The server doesn't start, or you can't log in over SSH

1. Connect a screen and a keyboard.
2. Restart it. In the menu at the start, choose an older entry: they are numbered, the newest is on top.
3. Log in at the keyboard, with the password from the installer. It works there even if SSH doesn't.
4. Correct the file, then `nix run .#apply`.

The versions of the last 30 days are kept.

## The internet is gone for the whole house

The server is the house's DNS. First let the router answer again: [dns.md](dns.md#go-back). Then repair the server in peace.

## An app's data is broken

Going back a version doesn't change data. Take it from the [backup](backup.md#get-an-apps-data-back). If an app doesn't start after going back, it had already changed its database for the newer version: that needs the backup from before, too.

## Switch an app off

Put the `#` back in front of its line, and apply. Its data stays in `/var/lib/<name>`, and is there again when you switch it on. To free the space, look at what is in the folder first: `sudo du -sh /var/lib/*`.
