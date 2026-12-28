# Tests

You don't need them to use your server. They are worth it before a bigger change to DNS, HTTPS, sign-on, alerts or backups.

| | What it does |
|---|---|
| `messages` | Makes typical mistakes, such as a missing SSH key, and checks that the build stops with a helpful message. Takes seconds |
| `quick-start` | Starts the server from the quick start in a virtual machine: names, pages, open ports, and whether it comes back after a freeze |
| `everything` | Starts two machines with everything switched on: names, pages, passkeys, alerts, the update reminder, and a backup that is made and restored |

GitHub runs them on every push. To run them yourself, on a machine with Linux, Nix and 8 GB of free memory:

```bash
nix flake check
```

Or only one:

```bash
nix build -L .#checks.x86_64-linux.quick-start
```

They use made-up homes, not your `home.nix`. To try your own machine without switching to it, build it:

```bash
nix build --no-link .#nixosConfigurations.server.config.system.build.toplevel
```

## What they can't test

The real certificate and the block lists, because the virtual machines have no internet; joining Tailscale; your real hardware; and unlocking the disk with the TPM chip.
