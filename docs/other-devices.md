# Names and links for other devices

`apps/other-devices.nix`. Gives things that run elsewhere, such as Home Assistant, a NAS or a printer, a name with HTTPS and a link on the start page.

1. In `apps/other-devices.nix`, fill in `devices`. The example there is Home Assistant.
2. Remove the `#` in front of `../../apps/other-devices.nix` in the `default.nix` of **one** machine.
3. ```bash
   nix run .#apply
   ```

Icons: any name from [this list](https://pictogrammers.com/library/mdi/), with `mdi-` in front.

## If the page doesn't open

- **Home Assistant says `400: Bad Request`.** It has to trust your server first. Add this to its `configuration.yaml`, with your server's address, and restart it:
  ```yaml
  http:
    use_x_forwarded_for: true
    trusted_proxies:
      - 192.168.1.10
  ```
- **`502`:** the server can't reach the device. Check the address and the port, and that the device has a [fixed address](router.md).
- **The device only speaks HTTPS**, with a certificate of its own, as many NAS devices do. Then replace the `extraConfig` line in the file for it:
  ```nix
  extraConfig = ''
    reverse_proxy https://${device.address} {
      transport http {
        tls_insecure_skip_verify
      }
    }
  '';
  ```
