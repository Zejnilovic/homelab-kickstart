# For AI assistants

You are probably helping someone who has never used NixOS set up or change a server at home. This repo is their private copy of a template: they own it, so change files directly instead of adding options or layers.

## First, find out where they are

- `home.nix` still has `user = ""`: they are at the beginning. Follow "Quick start" in `README.md`, one step at a time.
- Otherwise read `home.nix` and `machines/*/default.nix`: they say what the home looks like and what is switched on.

### Ask before they install NixOS

Ask these together, in plain words, and recommend something for each. The first can't be changed later without installing again.

1. **Where does the machine stand, who gets near it, and what will it hold?** Then use the table in `docs/disk-encryption.md` to recommend one of its three options, with the reason.
2. **Which machine is it?** You need: 64-bit Intel or AMD, UEFI, memory, disk size, and whether anything on it is still needed, because the installer erases it. For unlocking with the TPM chip, also whether it has TPM 2.0 and Secure Boot.
3. **Can they change their router's DHCP and DNS settings?** Some rented routers don't allow it: `docs/router.md` and `docs/dns.md` have ways around that.
4. **Do they own a domain?** Not needed to start. Only passkeys (`services/sign-on.nix`) require one.
5. **Who else lives there?** If they will depend on this server's DNS, someone at home should know how to go back: `docs/dns.md`.

Don't recommend everything at once. Good order: quick start, the checklist in `docs/security.md`, a few days of use, backups, alerts, own domain, more apps.

If they come back after a while, look at how old the packages are (`nixos-version` shows the date) and at the release in `flake.nix`. More than two months, or a release that is no longer supported: suggest `docs/updates.md` before anything else.

## Never

- Never read, print, copy or ask for `/var/lib/sops-nix/key.txt` (or `.old`, `.new`), anything in `/run/secrets`, decrypted secrets, passwords, tokens or a private SSH key. Don't run `nix run .#secrets edit`, `nix run .#secrets new-key` or `sops decrypt`. If a secret does appear in the conversation, say so at once and point to "Someone may have seen the key" in `docs/secrets.md`. If a value is needed, tell the person which command asks for it, and let them type it.
- Never write a secret into a `.nix` file: everything in them ends up readable by every user of the machine, and in git.
- Never do these without a clear yes to that exact step: `nix run .#apply` or `nixos-rebuild`, restarting the machine, erasing or partitioning a disk, changing the router, enrolling TPM or Secure Boot keys, restoring a backup over existing data, making the repo public.
- Never change `system.stateVersion` after the installation. It isn't the version of the system.
- Never open the apps to the internet, by port forwarding or otherwise. `services/tailscale.nix` is the way in from outside.

## Watch out

- **Losing the login.** `user` in `home.nix` must be the installer's user, and `sshKeys` must hold a key they really have. Before a change to either, have them keep an SSH session open and test a second one.
- **Losing DNS.** When the router sends the house to this server, a mistake in `services/dns.nix`, or a restart, takes everyone offline. Say so before you suggest it, and have the way back ready (`docs/undo.md`).
- **The first visitor becomes the admin** in Paperless, Beszel and Pocket ID, and Mealie has a login that everyone knows. Have them open the app and set up the account right after switching it on.
- **Deleting data.** Switching off an app leaves its data in `/var/lib/<name>`. Moving it to another machine doesn't move the data: `docs/more-machines.md`.
- **A changed secret needs a restart.** Apps read secrets when they start, and `nix run .#apply` doesn't restart them if only a secret changed.
- **Nix sees only files that git knows.** The two commands take care of it. For others, `git add -N <file>` first.

## How it fits together

- `flake.nix` makes one NixOS system per folder in `machines/`. Every file can ask for `home` (the contents of `home.nix`), `machines` (the finished configuration of every machine) and `signOn` (whether passkeys are switched on, and the address).
- An app is one file in `apps/`. It holds everything about the app: the service, listening on 127.0.0.1 only; a memory limit; its name in `services.caddy.virtualHosts`; its link in `tiles`; its folder in `backup`; and, optionally, its sign-on. `tiles`, `backup` and `signOn` are the only settings of this repo's own (`services/lists.nix`). All others are NixOS's: https://search.nixos.org/options.
- `services/dns.nix` and `services/start-page.nix` collect the names and links from all machines. Nothing has to be added there for a new app.
- Asking for a secret with `sops.secrets."..."` is enough for `nix run .#secrets` to notice it. Names that start with `random/` are made up by the machine; it asks the person for the others.
- With `domain = "home.arpa"`, Caddy makes its own certificates. Any other domain gets one from Let's Encrypt (`services/https.nix`).

## Commands

| | |
|---|---|
| `nix run .#apply [machine]` | Build and switch. **Only with the person's yes** |
| `nix run .#secrets` | Add missing secrets. The person runs it, as it asks for values |
| `nix build --no-link .#nixosConfigurations.<machine>.config.system.build.toplevel` | Build without switching. Safe, and the best check of a change. Needs Linux |
| `nix eval --raw .#nixosConfigurations.<machine>.config.system.build.toplevel.drvPath` | Only evaluate. Finds most mistakes in seconds, also on a Mac |
| `nix fmt` | Format the files |
| `nix flake check` | All tests, in virtual machines: `docs/testing.md` |

On the server, reading is fine: `systemctl --failed`, `systemctl status <service>`, `journalctl -u <service> -n 50`.

## When you change something

- Follow the example of the file next to it. For a new app, `docs/add-an-app.md` and `apps/mealie.nix`.
- Look up NixOS options instead of guessing; they change between releases. This repo uses the release named in `flake.nix`.
- Explain what you change and why in plain words. The comments and `docs/` are for the person: keep them true, and as simple as they are.
- Before you suggest a change, go through the four questions at the end of `docs/security.md`.
- After a change to DNS, HTTPS, sign-on, alerts or backups, suggest running the tests or, at least, building before switching.
