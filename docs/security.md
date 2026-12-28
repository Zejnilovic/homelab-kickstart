# Security

What protects your server, what doesn't, and what is up to you.

## How it is protected

| | |
|---|---|
| **From the internet** | Nothing is open to it, as long as you don't open ports in your router. Your router is the wall |
| **From your home network** | Only SSH, web pages (80, 443) and, on the DNS server, DNS (53) can be reached. The apps themselves listen only inside the server; Caddy passes pages on to them |
| **Logging in to the server** | Only with an SSH key. Passwords don't work over the network, and `root` can't log in. For anything important, `sudo` asks for your password too |
| **Between your browser and the server** | Everything is encrypted, with `home.arpa` too. There the browser only can't check *who* it talks to |
| **Passwords and tokens in this repo** | Encrypted: [secrets.md](secrets.md) |
| **Backups** | Encrypted before they leave the server |
| **The disk** | Only if you decided so when you installed: [disk-encryption.md](disk-encryption.md) |

## What it doesn't protect against

- **Someone in your network.** Guests, a smart TV or an infected laptop can open the login pages of your apps, and everything that has no login: the start page, and the PDF and image tools. Put guests in your router's guest network. It keeps them away from the server, and most smart devices belong there as well.
- **Weak app passwords.** Use a different one for each app, from a password manager.
- **Mistakes in the apps.** They are made by others. Updates fix what is found, but only if you install them: [updates.md](updates.md).
- **An app reading another app's files.** Each app runs as a user of its own, and most are locked in further by NixOS. That is good protection, but not a wall.
- **You, by accident.** That is what [backups](backup.md) are for.

## Who can take over your server

These are worth protecting as much as the server itself:

| Who has | Can |
|---|---|
| Your **SSH key** and your sudo password | Do everything |
| Your **GitHub account** | Change your copy of this repo. The next time you run `git pull` and `nix run .#apply`, the server does what they wrote |
| The **key to the secrets**, and the repo | Read every password and token in it: [secrets.md](secrets.md#someone-may-have-seen-the-key) |
| The **DNS account of your domain** | Get certificates in your name, and send people elsewhere |
| Your **Tailscale account** | Add a device of theirs to your network |
| The **server itself**, in their hands | Read the disk, unless it is encrypted |

You also trust those who make what runs here: NixOS and its packages, sops-nix, and the makers of the apps. `flake.lock` pins exact versions, so nothing changes until you update.

## What to do

Once:

- [ ] Give your SSH key a passphrase. If it has none: `ssh-keygen -p -f ~/.ssh/id_ed25519` on your laptop.
- [ ] Turn on two-factor sign-in at GitHub, and at your domain's and Tailscale's accounts if you have them.
- [ ] Check that your copy on GitHub says *Private*.
- [ ] Change Mealie's first login. Create your account in each app right after switching it on: in some, the first visitor becomes the admin.
- [ ] Save the key to the secrets in your password manager: [secrets.md](secrets.md#the-key).
- [ ] Check that your router has no open ports, and turn off *UPnP*, with which devices can open them on their own.

Every month:

- [ ] Install [updates](updates.md). [Alerts](alerts.md) remind you if you forget for two months.
- [ ] Look at whether the last [backup](backup.md) is from last night.

## When something happens

**You lost your laptop, or someone may have your SSH key.** Make a new key on another computer with `ssh-keygen -t ed25519`. In `home.nix`, replace the old line in `sshKeys` with its public half. Log in at the server's own keyboard, get the change with `git pull`, and run `nix run .#apply`. The old key stops working at once. Also remove it from GitHub, if you use it there, and sign the laptop out of GitHub and Tailscale.

**Someone may have seen the key to the secrets, or a password ended up in git.** [secrets.md](secrets.md#someone-may-have-seen-the-key).

**You think someone is on the server.** Pull its network cable, and let the router do DNS again: [dns.md](dns.md#go-back). Don't try to clean it. Install it again, which this repo makes easy, with a **new** key and new secrets, and bring back the data from a backup made before it happened.

**Who logged in?** This lists it:

```bash
journalctl -u 'sshd*' --since "7 days ago" --no-pager | grep Accepted
```

## If you change things

Before you switch to a change, these four questions catch most mistakes:

1. Does the new app listen on `127.0.0.1`? `ss -tln` shows it.
2. Does it have a login, and who becomes its admin?
3. Did you write a password or token into a `.nix` file? Every user of the server could read it, and it stays in git: [secrets.md](secrets.md).
4. Does a line with `allowedTCPPorts` open more than you need?

**Working with an AI?** It needs to see the files in this repo, but never your secrets, the key, or a private SSH key. [AGENTS.md](../AGENTS.md) tells it so, but an AI can make mistakes: read what it wants to run before you agree.
