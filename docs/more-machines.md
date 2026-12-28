# More than one machine

Any number of machines can share this repo. Each app runs on one of them. The names, the start page and passkeys work across all of them without extra settings.

## Add one

The example is called `nas`.

1. Install NixOS on it, and give it a fixed address: step 2 of the [quick start](../README.md#quick-start). Use the same login name as on the first.
2. In `home.nix`, add its address:
   ```nix
   addresses = {
     server = "192.168.1.10";
     nas = "192.168.1.11";
   };
   ```
3. Copy the folder `machines/server` to `machines/nas`. In its `default.nix`, keep only what should run there. **Not `dns.nix` and `start-page.nix`**: they are on the first machine.
4. On the new machine, as in step 4 of the quick start: get the repo, copy its own `hardware-configuration.nix` to `machines/nas/hardware.nix`, and check `boot.` and `system.stateVersion`.
5. If you use secrets, put your key on it: [secrets.md](secrets.md#the-key).
6. On the new machine:
   ```bash
   nix --extra-experimental-features 'nix-command flakes' run .#apply nas
   ```
7. Commit and push. Then, on the first machine, `git pull && nix run .#apply`, so that its DNS learns the new names.

From then on, you can do everything from one place. This switches the other machine over SSH, and asks for its password:

```bash
nix run .#apply nas
```

For that, the machine you type it on needs an SSH key (`ssh-keygen -t ed25519`), and its public half in `sshKeys` in `home.nix`.

## What goes where

| | |
|---|---|
| `dns.nix`, `start-page.nix`, `sign-on.nix`, `other-devices.nix` | On one machine |
| Each app | On one machine. The build stops if two serve the same name |
| `backup.nix`, `alerts.nix` | On every machine with apps |
| `tailscale.nix` | On every machine with apps you want to reach from outside |

**Order matters** when names change: first apply the machine that has the app, then the one with DNS.

## Move an app

Its data doesn't move by itself: on the new machine it starts empty, and Mealie starts with the login that everyone knows. With [backups](backup.md) on both:

1. Make a fresh backup on the old machine: `sudo systemctl start restic-backups-home`.
2. Move the app's line from one `default.nix` to the other.
3. Apply the old machine, then the new one.
4. On the new one, [bring back its data](backup.md#get-an-apps-data-back), with the **old** machine's name after `--host`. Then set the owner, as in [The server died](backup.md#the-server-died).
5. Apply the machine with DNS.

## A second DNS server?

You can import `dns.nix` on two machines. Both then know all names and block the same. It helps only if your router can hand out both addresses. Update one at a time.
