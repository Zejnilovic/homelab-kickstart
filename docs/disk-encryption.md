# Encrypt the disk?

**Decide before you install NixOS.** Changing it later means installing again.

## What it protects against

| What happens | Without | With a passphrase | With the TPM chip |
|---|---|---|---|
| You sell the disk, throw it away or send it in for repair | Everything on it can be read, unless you wipe it | Safe | Safe |
| Someone steals only the disk | Can be read | Safe | Safe |
| A burglar takes the whole server | Can be read | Safe once it has lost power | It starts and unlocks itself, but shows only a login. Safe from most thieves, not from a laboratory |
| Someone at the server starts it from a USB stick | Can be read and changed | Safe | Safe |
| Someone breaks in over the network, or guesses a password | **No help.** The disk is open while the server runs | **No help** | **No help** |
| The disk dies | **No help.** You need a [backup](backup.md) | **No help** | **No help** |

## What it costs

| | Nothing | Passphrase | TPM chip |
|---|---|---|---|
| Work now | None | One tick in the installer | An hour, with settings in the firmware |
| After a power cut | Starts by itself | **Waits for the passphrase, with a screen and keyboard.** Until then the house has no DNS | Starts by itself |
| What can go wrong | Nothing | You forget the passphrase: everything is lost | A firmware update or reset makes it ask for the passphrase once |
| Speed | | Not noticeable on a PC of the last ten years | The same |

## Which one?

- **None**, if it holds recipes and an inventory, and nobody else gets near it. Wipe the disk before you give it away. This is a sensible choice, and the easiest to live with.
- **The TPM chip**, if it holds papers, photos or other people's data, **and** the house depends on its DNS, **and** the machine has TPM 2.0 and Secure Boot. Most PCs from 2016 on do.
- **A passphrase**, if it holds such data, and someone is always there to type it, or DNS isn't on this machine. Or if you want the strongest protection against losing the whole machine.
- **Not sure?** Choose the passphrase in the installer. You can add the TPM chip later without installing again, but not the encryption itself.

Backups are encrypted in any case.

### For AI assistants

Ask what the server will hold, who can get to it, whether the house will use its DNS, and whether it has TPM 2.0 and Secure Boot. Recommend one option, with the reason and its price. Don't recommend encryption just because it sounds safer: for a recipe server, a house without internet after a power cut is the bigger problem. Say clearly that it doesn't replace backups, or good passwords.

## Set it up: passphrase

1. In the NixOS installer, under *Partitions*, choose *Erase disk*, *No swap*, and tick *Encrypt system*.
2. Choose a passphrase of five or more random words. The keyboard may have the US layout when you type it at the start, so avoid characters that are elsewhere on yours, such as y, z and symbols.
3. **Save it in your password manager.** Nobody can help you if it is lost.

That's all. The installer's `hardware-configuration.nix` holds what the server needs to know.

Why *No swap*: the installer encrypts swap as a second disk, and the TPM chip can then unlock only one of them. If you need swap, add `swapDevices = [ { device = "/var/lib/swapfile"; size = 4096; } ];` (4 GB) to the machine's `default.nix`. It is on the encrypted disk.

## Set it up: TPM chip

The chip is part of the PC. It keeps the disk's key, and gives it out only when the PC starts in exactly the way it did when you stored it. Secure Boot makes sure of that: the firmware starts only programs signed with your own key.

**How well tested is this?** The settings in `services/unlock-with-tpm.nix` run on a real mini PC, but NixOS was installed there in another way. The steps for adding them to an installed system haven't been tried on many machines. The passphrase keeps working all the time, so the worst case is typing it. Do this before the server holds anything important, and with an hour of time, a screen and a keyboard.

**You need:** a disk encrypted as above, without swap, and a firmware password or a place where nobody changes its settings unnoticed.

1. **Check the chip.** This must list one:
   ```bash
   systemd-cryptenroll --tpm2-device=list
   ```
2. **Put Secure Boot into setup mode**, so that it accepts your key. In the firmware's settings (Del or F2 right after turning it on), find *Secure Boot* and choose *Reset to setup mode*, *Clear Secure Boot keys* or similar. Start the server again. This must say `Setup Mode: Enabled`:
   ```bash
   nix run nixpkgs#sbctl -- status
   ```
3. **Switch it on.** Remove the `#` in front of `../../services/unlock-with-tpm.nix` in the machine's `default.nix`, then:
   ```bash
   nix run .#apply
   ```
4. **Restart, and type the passphrase.** Then this must say `Setup Mode: Disabled` and `Secure Boot: Enabled`. If Secure Boot is disabled, turn it on in the firmware, **without** resetting the keys:
   ```bash
   sudo sbctl status
   ```
   If it still says `Setup Mode: Enabled`, stop here: your key wasn't stored, and the chip would protect nothing. Everything works as before, with the passphrase.
5. **Check the lock.** This must *not* be all zeros. If it is, stop here too, or someone could swap the disk and get the key:
   ```bash
   sudo systemd-analyze pcrs 15
   ```
6. **Store the disk's key in the chip.** First find the encrypted partition: the one of type `crypto_LUKS`.
   ```bash
   lsblk -f
   ```
   Then, with its name in place of `/dev/sda2`. It asks for the passphrase:
   ```bash
   sudo systemd-cryptenroll --wipe-slot=tpm2 --tpm2-device=auto --tpm2-pcrs=7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 /dev/sda2
   ```
7. **Test both ways.** Pull the plug and put it back: the server must start without anyone touching it. Then turn Secure Boot off in the firmware: it must ask for the passphrase. Turn it on again.

### If it asks for the passphrase again

Something about the start has changed, usually by a firmware update or reset. Type the passphrase. Check with `sudo sbctl status` that Secure Boot is on, then repeat step 6.

### What the options mean

`7` ties the key to Secure Boot with your key. `15` with zeros means "only if no disk has been unlocked since the start". Don't add others: they change with normal updates, and the server would stop at the passphrase each time.

### Switch it off again

Put the `#` back and apply. Remove the key from the chip with `sudo systemd-cryptenroll --wipe-slot=tpm2 /dev/sda2`. The server asks for the passphrase from then on. Turn off Secure Boot in the firmware as well: systemd-boot isn't signed with your key, so the firmware wouldn't start it.
