# Updates

**Nothing updates by itself.** Your server stays exactly as it is until you update it. That way it doesn't break overnight, but known security holes also stay open. So decide now how you'll do it. If [alerts](alerts.md) are on, your phone reminds you when the packages are older than two months.

## Choose a way

| | How | For whom |
|---|---|---|
| **By hand** | Two commands, once a month. Put it in your calendar | Everyone. Start with this |
| **GitHub prepares it** | Every Monday, GitHub tries the newest packages and tells you whether everything still works. You press a button and run one command | When you like the setup, and want less risk |
| **Fully automatic** | Not included, see [below](#why-not-fully-automatic) | |

**Don't wait for the monthly date** when the news are about a serious hole in something you run, such as OpenSSH, Linux, or one of your apps. To hear about an app's holes, open its page on GitHub and choose *Watch → Custom → Security alerts*.

## By hand

On the server, in the repo's folder:

```bash
nix flake update
```
```bash
nix run .#apply
```

Open your apps, and see whether they work. Then save it:

```bash
git add -A && git commit -m "Update packages" && git push
```

`flake.lock` holds the exact version of everything, and the first command moves it to the newest versions of your NixOS release. If something broke: [undo.md](undo.md).

## GitHub prepares it

`.github/workflows/update.yml` runs every Monday, once you allow it. In your copy on GitHub: *Settings → Actions → General → Allow GitHub Actions to create and approve pull requests*.

1. You get a pull request called *Update packages*.
2. Look at the newest **Check** run for the branch `update/weekly`, under *Actions*. It has built your server and tried everything in virtual machines. A second run may say *action required*: ignore it. GitHub doesn't trust pull requests made by its own robot, and the first run has checked the same.
3. If it is green, merge the pull request. On the server:
   ```bash
   git pull && nix run .#apply
   ```

If it is red, wait: next Monday it tries again. Often a package was broken for a few days.

In a private repo, this uses up GitHub's free minutes. If they run out, delete the `test` part of `check.yml`, which takes the longest.

GitHub never touches your server. It only changes a file in the repo, and has no access to your secrets.

## What an update covers

| | Updated by | |
|---|---|---|
| NixOS, Linux, OpenSSH, DNS, Caddy, sops, all apps from NixOS | `nix flake update` | Security fixes usually arrive within days |
| The Linux kernel | The same, **and a restart** | Until then, the old one keeps running |
| MAZANOKE, in `apps/image-tools.nix` | By hand, in that file | Runs only inside your browser |
| Apps you added as containers | By hand, their version in your file | [add-an-app.md](add-an-app.md#it-exists-only-as-a-container) |
| The ad blocking lists | By themselves, daily | |
| The certificate | By itself | |
| The PC's firmware | By hand, from its maker | Rarely needed. With the TPM chip, it asks for the passphrase once afterwards |
| The files of this repo | Never. They are yours | |

**Restart about once a month**, after an update, when nobody needs the internet. This says whether there is a new kernel: if it prints two different lines, a restart is due.

```bash
readlink /run/booted-system/kernel /run/current-system/kernel
```
```bash
sudo reboot
```

If you chose a passphrase for the disk, be there to type it.

## Move to a new NixOS release

There is one every May and November. **This isn't optional:** the old release gets security fixes for only about a month longer, and `nix flake update` alone doesn't move you.

1. Read the [release notes](https://nixos.org/manual/nixos/stable/release-notes) for the apps you use.
2. Make a [backup](backup.md). Apps change their databases for the new version, and going back afterwards needs the old data.
3. In `flake.nix`, change `nixos-26.11` to the new release, such as `nixos-27.05`.
4. Update by hand, as above. If it complains about an option, the message usually says what replaced it. An AI is good at this part.
5. Restart.

**Never** change `system.stateVersion`. It isn't the version of the system. It says how old the apps' data is, and changing it can make an app look for its data in the wrong place.

## Why not fully automatic?

NixOS can do it (`system.autoUpgrade`), and for a server that only you use, it can be right. It isn't here because this server is the house's DNS: an update that goes wrong at night would mean a morning without internet, and perhaps nobody at home who can fix it. An app's update can also change its data in a way that going back doesn't undo.

If you want it anyway, set up [backups](backup.md) and [alerts](alerts.md) first, so that a bad night costs you little and you hear about it.
