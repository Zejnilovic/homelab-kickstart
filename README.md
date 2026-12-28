# homelab-kickstart

A starting point for a home server that is:

- **Small.** You can read all of it in an evening.
- **Explained.** Every file says what it does, what it needs and why.
- **Yours.** You copy it, and from then on you change it as you like.

It is **not** a product or a framework. Nothing here updates your copy, and nobody but you has access to your server.

It turns a spare PC into a server with ad blocking for the whole house, a start page and a recipe app. More is one line away: documents, an inventory, PDF and image tools, backups, alerts on your phone, access from outside, and signing in with a passkey.

It is built on [NixOS](https://nixos.org), a Linux system described by text files. The files in this repo *are* the server: if it breaks, you go back to the version before; if it dies, you make the same one again.

## Is it for you?

| You need | |
|---|---|
| A PC you can wipe | 64-bit Intel or AMD, from about 2012 on, with 4 GB of memory (8 GB for documents) and a 60 GB disk. A mini PC is ideal |
| A network cable to your router | Wi-Fi works, but not well enough for the house's DNS |
| A GitHub account | For your private copy of this repo |
| An afternoon, and some curiosity | You don't have to know Nix. An AI assistant helps a lot, and [AGENTS.md](AGENTS.md) tells it how |

Don't use it for something others depend on for their work, and don't open it to the internet: it is made for your home network.

**Working with an AI?** Give it your copy of this repo and say: "Read AGENTS.md, then help me set up my server."

## Quick start

No domain, no accounts beyond GitHub, no passwords in files. Those come later, if you want them.

### 1. Decide one thing first: encrypt the disk?

You can't add this later without installing again. In short:

- **No** is fine if nobody else gets near the machine and you'd wipe the disk before selling it.
- **Yes** if it will hold papers or photos you wouldn't want a burglar to read. The server then waits for a passphrase at every start, until you teach it to unlock itself.

[docs/disk-encryption.md](docs/disk-encryption.md) helps you decide.

### 2. Install NixOS

**This erases everything on the PC.**

1. Download the *Graphical ISO image* from [nixos.org/download](https://nixos.org/download/#nixos-iso) and write it to a USB stick, for example with [balenaEtcher](https://etcher.balena.io).
2. Start the PC from the stick, usually with F12, F11 or Esc right after turning it on, and follow the installer:
   - **Users:** remember the login name.
   - **Desktop:** *No desktop*.
   - **Partitions:** *Erase disk*, with *No swap*. Tick *Encrypt system* if you decided so in step 1.
3. Restart without the stick, and log in at the PC's keyboard.
4. Find its address. In the output of this, it is the one that starts with `192.168.` or `10.`:
   ```bash
   ip -4 address
   ```
5. Tell your router to always give it this address: [docs/router.md](docs/router.md).

### 3. Make your copy

1. At the top of [this repo's page](https://github.com/Zejnilovic/homelab-kickstart), choose **Use this template → Create a new repository**. Name it `homelab` and make it **Private**. Don't use *Fork*: a fork is public, and yours will describe your home.
2. In your copy, open `home.nix`, click the pencil, and fill in `user`, `sshKeys`, `addresses` and `timeZone`. The file explains each. Then **Commit changes**.

### 4. Switch the server to it

At the server's keyboard, with your own GitHub name in the third line:

```bash
nix-shell -p git gh
```
```bash
gh auth login --hostname github.com --git-protocol https --web
```

It asks *Authenticate Git with your GitHub credentials?* Answer **n**: the server has its own way for that, which keeps working after updates. Then it shows a code. Enter it on your laptop or phone, at [github.com/login/device](https://github.com/login/device).

```bash
gh repo clone YOUR-NAME/homelab && cd homelab
```
```bash
cp /etc/nixos/hardware-configuration.nix machines/server/hardware.nix
```

Compare `/etc/nixos/configuration.nix` with `machines/server/default.nix`: copy `system.stateVersion`, and the lines starting with `boot.` if they differ. `nano machines/server/default.nix` opens the file; Ctrl+O and Enter save it, Ctrl+X closes it.

```bash
nix --extra-experimental-features 'nix-command flakes' run .#apply server
```

If you forgot something, it says so and changes nothing. The first time, it downloads for some minutes. It ends with `DNS works` and the address of your start page.

### 5. Use it

1. On your laptop, set the DNS server to your server's address, only there for now: [docs/dns.md](docs/dns.md).
2. Open `https://start.home.arpa`. The browser warns that it doesn't know the certificate. On your own network that is expected: continue anyway. [Your own domain](docs/https.md) makes the warning go away.
3. Open **Recipes** and sign in with `changeme@example.com` and `MyPassword`. Change both at once.
4. Save your work. The first two lines are needed once:
   ```bash
   git config --global user.name "Your Name"
   ```
   ```bash
   git config --global user.email "you@example.com"
   ```
   ```bash
   git add -A && git commit -m "My server" && git push
   ```
5. When it has worked for some days, let your router send the whole house to it: [docs/dns.md](docs/dns.md). Read there first how to go back.

## Change something

From your laptop, `ssh YOUR-USER@192.168.1.10` (your server's address) gets you in. In the folder `homelab`:

1. Change a file. To switch on an app, remove the `#` in front of its line in `machines/server/default.nix`.
2. `nix run .#secrets`, if the file you switched on says it needs secrets.
3. `nix run .#apply`
4. `git add -A && git commit -m "What I changed" && git push`

Went wrong? [docs/undo.md](docs/undo.md).

## Keep it safe

Nothing here is open to the internet, only your SSH key gets into the server, and passwords in the repo are encrypted. The rest is up to you: [docs/security.md](docs/security.md) has a short checklist. Do it in the first week.

## What to add next

In this order:

| | Why | |
|---|---|---|
| 1 | **Backups** | Before any app holds something you'd miss | [docs/backup.md](docs/backup.md) |
| 2 | **Alerts** | So that you know when something fails, backups included, or when it's time to update | [docs/alerts.md](docs/alerts.md) |
| 3 | **Your own domain** | No more warnings in the browser. About 10 € a year | [docs/https.md](docs/https.md) |
| 4 | **Apps** | Documents, inventory, PDF and image tools | [docs/apps.md](docs/apps.md) |
| 5 | **Access from outside** | On your own devices only | [docs/tailscale.md](docs/tailscale.md) |

And if you want them: [charts of the server's load](docs/monitoring.md), [one sign-in with a passkey for all apps](docs/sign-on.md), [names for other devices](docs/other-devices.md), [a second machine](docs/more-machines.md), [an app of your own choice](docs/add-an-app.md).

**Nothing updates by itself.** Once a month, install [updates](docs/updates.md).

## What is where

| | |
|---|---|
| `home.nix` | Your home: login, addresses, domain. Start here |
| `machines/<name>/` | One folder per machine: what runs there, and its hardware |
| `apps/` | One file per app |
| `services/` | What the apps need: DNS, HTTPS, backups and so on |
| `secrets.yaml` | Your passwords and tokens, encrypted. Doesn't exist until you need it: [docs/secrets.md](docs/secrets.md) |
| `commands/` | `nix run .#apply` and `nix run .#secrets` |
| `docs/` | How to set up, use and fix each part |
| `tests/` | Start all of this in virtual machines and check that it works: [docs/testing.md](docs/testing.md) |
| `flake.nix`, `flake.lock` | Tie the files together, and pin the exact version of every package |

## Good to know

- **Copies don't follow the kickstart.** Packages, with their security fixes, come from NixOS, not from here. If this repo gets something you like, copy the file.
- **It is shared as it is.** It runs a real home, but it comes without support or warranty: [LICENSE](LICENSE).
