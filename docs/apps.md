# The apps

To switch one on, remove the `#` in front of its line in `machines/server/default.nix` and run `nix run .#apply`. To switch it off, put the `#` back: its data stays.

The names below are with `home.arpa`. With [your own domain](https.md), use that.

| App | For | Memory | Data to back up |
|---|---|---|---|
| [Mealie](#mealie-recipes) | Recipes, meal plans, shopping lists | 300 MB | `mealie` |
| [Homebox](#homebox-inventory) | What you own, with receipts and manuals | 100 MB | `homebox` |
| [Paperless](#paperless-documents) | Scanned papers, searchable | 1 GB, up to 3 | `paperless` |
| [PDF tools](#pdf-tools-and-image-tools) | Merge, split, convert | None | None |
| [Image tools](#pdf-tools-and-image-tools) | Shrink, convert | None | None |

Something else? [add-an-app.md](add-an-app.md).

## Mealie: recipes

`https://recipes.home.arpa` · [its documentation](https://docs.mealie.io)

- **At once:** sign in with `changeme@example.com` and `MyPassword`, and change both under your profile. Until then, anyone in your network can sign in as the admin.
- **Others:** invite them from Mealie's settings. Nobody can register without an invitation.
- **Tip:** it reads recipes from most cooking sites: *Create → Import*, and paste the address.
- **On the phone:** open it in the browser and choose *Add to home screen*.

## Homebox: inventory

`https://homebox.home.arpa` · [its documentation](https://homebox.software)

- **At once:** register your account.
- **Others:** invite them from Homebox's *Profile* page. Someone who registers without the invitation gets a separate, empty inventory.
- **Afterwards:** set `HBOX_OPTIONS_ALLOW_REGISTRATION` to `"false"` in `apps/homebox.nix`, and apply. Invitations still work.

## Paperless: documents

`https://documents.home.arpa` · [its documentation](https://docs.paperless-ngx.com)

- **Before:** switch on [backups](backup.md). And think about [disk encryption](disk-encryption.md): these are the papers a burglar would like.
- **Set your languages** in `apps/paperless.nix`, for example `[ "deu" "eng" ]`. It reads English if you don't.
- **At once:** create your account. The first one becomes the admin, who sees every document.
- **Others:** the admin adds them under *Settings → Users & Groups*. A document belongs to whoever uploads it, and others see it only when it is shared.
- **Use:** drag files into the page. For paper, use a scanner app on your phone and share the file with the page.
- **A big scan fails:** it may have run out of memory. `journalctl -u paperless-task-queue -n 50` says so. Scan fewer pages at once, or raise `MemoryMax`.
- Keep the originals of important papers, such as contracts and certificates.

## PDF tools and image tools

`https://pdf.home.arpa` ([BentoPDF](https://bentopdf.com)) and `https://images.home.arpa` ([MAZANOKE](https://github.com/civilblur/mazanoke))

- They work inside your browser. Files that you open aren't sent anywhere, not even to your server.
- Nothing to set up, no sign-in, no data.
- BentoPDF loads some of its larger parts from the internet when a tool needs them, so those don't work without it.
- MAZANOKE stays on its version until you change it in `apps/image-tools.nix`; the comment there says how.
