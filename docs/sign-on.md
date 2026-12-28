# One sign-in for all apps, with a passkey

`services/sign-on.nix`, with [Pocket ID](https://pocket-id.org). **Off by default.**

People sign in with their fingerprint, face or PIN instead of a password for each app. It works with Mealie, Homebox and Paperless.

**Worth it** if several people use several apps. **Not worth it** for one person: a password manager does the same, and there is one thing less that can break. The apps keep their own passwords too, so you can still get in when Pocket ID doesn't work.

It needs [a domain of your own](https.md). Browsers allow passkeys only on pages whose certificate they trust, so it can't work with `home.arpa`, and the build says so.

## Set it up

1. Get [your own domain](https.md) working first. The start page must open without a warning.
2. Remove the `#` in front of `../../services/sign-on.nix` in the `default.nix` of **one** machine.
3. ```bash
   nix run .#secrets && nix run .#apply
   ```
4. **At once**, open `https://id.example.com/setup`, with your domain, and create your account: the first visitor becomes the admin.
5. Under **Users**, edit yourself, and click the envelope next to your email address to mark it as verified. The apps refuse you until then.
6. Open an app and choose the passkey button.

If Homebox's button doesn't work the first time, it started before the certificate was ready. Restart it once: `sudo systemctl restart homebox`.

## Add someone

1. In Pocket ID, under **Users**, add them with their email address, and make a *login code* for them.
2. They open the code on their own phone or laptop and add a passkey.
3. They choose the passkey button in the apps.

What happens then differs:

| App | |
|---|---|
| Mealie | Finds their account by the email address, or makes one |
| Homebox | The same. For someone who should see *your* inventory, invite them from Homebox first and let them register, with the same address. Otherwise they get an empty one of their own |
| Paperless | Makes an account that can't do anything yet. Give it rights under *Settings → Users & Groups*. To connect the account you have, sign in with its password and use *My Profile* |

**Someone lost their phone:** make them a new login code, and remove the old passkey.

Only the admin can change email addresses. That is on purpose, as the comment in `services/sign-on.nix` explains. Don't change one half of it.

## Good to know

- After a power cut, it can take two minutes until it works again.
- Apps are added to Pocket ID once and never changed afterwards. If you change an app's name in the files, change its *callback URL* in Pocket ID's web page too.
- **Switching it off** again removes the passkey buttons. Everyone needs a password in each app by then.
