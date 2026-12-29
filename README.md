# homelab-kickstart

Turn a spare PC into a home server that blocks ads for the whole house and runs your own apps: recipes, documents, an inventory and more. You copy this repo, read it, and change it as you like.

[What you get](#what-you-get) · [Why use it](#why-use-it) · [Reasons not to](#reasons-not-to) · [What you need](#what-you-need) · [Quick start](#quick-start) · [Change something](#change-something)

<img src="docs/images/start-page.png" width="480" alt="The start page with everything switched on, a list of links: Documents, Image tools, Inventory, Monitoring, PDF tools, Recipes and Sign-in.">

*The start page with everything switched on. On the first day, it shows only Recipes.*

## What you get

### On from the start

- **Ad blocking** for every device that uses the server's DNS: try it on one, then switch the whole house. It blocks trackers too.
- **Recipes**, meal plans and shopping lists, with [Mealie](https://mealie.io).
- **A start page** with links to all your apps, each with a name of its own, such as `recipes.home.arpa`.
- **A safe base.** Nothing is open to the internet, connections to the apps are encrypted, and only your SSH key gets into the server over the network.
- **Undo.** If a change breaks something, one command brings back the version before.
- **A restart by itself** after a freeze, if the PC has a hardware timer for it.

### Switch on when you want it

For most of these, remove the `#` in front of a line and run one command. The guide says if there is more to do.

| | What it does | Needs |
|---|---|---|
| [Backups](docs/backup.md) | Every night, encrypted, with older versions to go back to | A USB disk, a NAS or online storage |
| [Alerts](docs/alerts.md) | A message on your phone when something fails, or when it's time to update | The free ntfy app |
| [Documents](docs/apps.md#paperless-documents) | Scanned papers you can search, with Paperless | 1 to 3 GB of memory |
| [Inventory](docs/apps.md#homebox-inventory) | What you own, with receipts and manuals, with Homebox | |
| [PDF and image tools](docs/apps.md#pdf-tools-and-image-tools) | Merge, split, shrink and convert, without sending files anywhere | |
| [Access from outside](docs/tailscale.md) | Your apps when you aren't at home, on your own devices only | A free Tailscale account |
| [Your own domain](docs/https.md) | No more certificate warnings in the browser | About 10 € a year |
| [Passkeys](docs/sign-on.md) | One sign-in for recipes, documents and inventory, with a fingerprint, face or PIN | Your own domain |
| [Charts](docs/monitoring.md) | The server's load, memory, disk and temperature | |
| [Other devices](docs/other-devices.md) | A name and a link for your NAS, printer or Home Assistant | |
| [An encrypted disk that unlocks itself](docs/disk-encryption.md) | Protects your data if someone takes the PC | A TPM 2 chip, and encryption chosen when you install |

It also works with [more than one machine](docs/more-machines.md), and you can [add any other app](docs/add-an-app.md). There is no photo library, file sharing, media server or smart home in it.

## Why use it

- **You can understand all of it.** Every file is short and says what it does, what it needs and why. You can read the whole repo in an evening.
- **The files are the server.** It is built on [NixOS](https://nixos.org), a Linux system described by text files. Nothing is set up by hand and forgotten: what runs, and in which version, is written down here.
- **Mistakes are cheap.** Every version of the last month is kept, and you can start an older one even if the newest doesn't start. Your apps' data isn't part of that; that is what backups are for.
- **A dead PC isn't the end.** Install the same server on another one, and bring back the data from the backup.
- **The parts fit together.** One file for an app brings its address, its link on the start page, its backup and its sign-in.
- **It is tested.** Every change here starts the whole setup in virtual machines, and checks the names, pages, alerts and restoring a backup. Your copy can do the same.
- **An AI can help you well.** The setup is all text, and [AGENTS.md](AGENTS.md) tells the assistant how it works, what to ask you, and what it must never touch.
- **It is yours.** Nothing here updates your copy, and nobody but you has access to your server.

## Reasons not to

- **The house will depend on it.** Once your router uses it for DNS, there is no internet while the server is off. [Going back](docs/dns.md#go-back) takes a few minutes.
- **You are the support.** When it breaks, the others at home come to you.
- **You work with text files and a terminal.** There is no web page where you install apps by clicking.
- **Updates are your job:** two commands once a month, and a new NixOS release twice a year.
- **It isn't for the internet or for work.** It is made for your home network, not for anything others depend on for their job.

Something else may suit you better:

- **Docker Compose on Debian or Ubuntu**, if you already know it and it works for you. Most apps come with instructions for it, and there is no Nix to learn. What you gain here is that the whole machine is written down, not only the apps, and that you can go back.
- **A NAS such as Synology, or a system such as Umbrel or CasaOS**, if you'd rather click than edit files, or mainly want a place for photos and files.

## What you need

| | |
|---|---|
| **A PC you can wipe** | 64-bit Intel or AMD with UEFI, from about 2012 on, with 4 GB of memory (8 GB for documents) and a 60 GB disk. A mini PC is ideal |
| **To install** | A USB stick, and a screen and keyboard for the PC |
| **A network cable to your router** | Wi-Fi works, but not well enough for the house's DNS |
| **Your router's settings** | To give the server a fixed address |
| **A laptop** | To use the server and to change it |
| **A GitHub account** | For your private copy of this repo |
| **Time** | An afternoon to start, then a little every month |
| **Money** | Nothing besides the PC and its electricity. A domain and online backups cost extra, if you want them |

You don't have to know Nix.

**Not sure whether it's for you?** Give this page to an AI assistant, tell it what you'd like to have at home and which PC you have, and ask. Once you have your copy, say: "Read AGENTS.md, then help me set up my server."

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

1. [Backups](docs/backup.md), before any app holds something you'd miss.
2. [Alerts](docs/alerts.md), so that you know when something fails, backups included, or when it's time to update.
3. [Your own domain](docs/https.md), if the warnings in the browser bother you.
4. [More apps](docs/apps.md).
5. [Access from outside](docs/tailscale.md).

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
- **It is shared as it is.** It grew out of a setup that runs a real home, but it comes without support or warranty: [LICENSE](LICENSE).
