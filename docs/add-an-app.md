# Add an app of your own choice

An app is one file in `apps/`.

1. **Look whether NixOS has it:** search for its name at [search.nixos.org/options](https://search.nixos.org/options). If there is `services.<name>.enable`, it is easy. If not, a container works: see below.
2. **Copy `apps/mealie.nix`**, the example, to `apps/<name>.nix`. Leave out the part about passkeys.
3. **Change these:**

   | | |
   |---|---|
   | `services.<name>` | `enable = true;`, and the options that make it listen on `127.0.0.1` with a port that no other app here has |
   | `MemoryMax` | A bit more than it needs. Its documentation says how much that is |
   | `services.caddy.virtualHosts` | The name, and the same port |
   | `tiles` | The title, the icon and a few words |
   | `backup` | Its folder in `/var/lib`, and the services that write to it |

4. **Add its line** to `imports` in `machines/server/default.nix`.
5. ```bash
   nix run .#apply
   ```
6. **Open it, and set up its admin account at once.**

Ports in use: 1411, 1414, 3000, 5335, 7745, 8082, 8090, 9000, 28981, 45876.

## Check it

- `systemctl status <name>` says *active (running)*.
- `ss -tlnp` shows its port with `127.0.0.1` in front, not `0.0.0.0` or `*`.
- After the next backup, `sudo ls /var/lib/backup/<name>` shows its files.

## It needs a password or token

Never write it into the file. Ask for a secret instead:

```nix
sops.secrets."myapp/token" = { };
```

`nix run .#secrets` then asks for it. A name that starts with `random/` is made up for you. The app gets it as a file, `config.sops.secrets."myapp/token".path`: most NixOS options for passwords end in `File` and want exactly that. If the app runs as a user of its own and can't read the file, add `owner = "<user>";` between the braces.

## It exists only as a container

```nix
virtualisation.oci-containers.containers.myapp = {
  image = "ghcr.io/example/myapp:1.2.3"; # an exact version, never "latest"
  ports = [ "127.0.0.1:8500:8080" ]; # with 127.0.0.1, or it is open to the whole network
  volumes = [ "/var/lib/myapp:/data" ];
};
systemd.tmpfiles.rules = [ "d /var/lib/myapp 0700 root root" ];
```

The service is called `podman-myapp`. `nix flake update` doesn't update containers: change the version by hand.
