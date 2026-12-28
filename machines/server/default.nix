# The machine called "server". The name comes from the folder's name.
{
  imports = [
    ./hardware.nix

    # What runs here. Remove the # in front of a line to switch something on, then run
    # `nix run .#apply`. Each file says at its top what it is and what it needs.

    # The basics
    ../../services/dns.nix
    ../../services/start-page.nix

    # Apps
    ../../apps/mealie.nix
    # ../../apps/homebox.nix
    # ../../apps/paperless.nix
    # ../../apps/pdf-tools.nix
    # ../../apps/image-tools.nix
    # ../../apps/other-devices.nix

    # Worth adding soon
    # ../../services/backup.nix
    # ../../services/alerts.nix

    # When you want more
    # ../../services/monitoring.nix
    # ../../services/tailscale.nix
    # ../../services/sign-on.nix
    # ../../services/unlock-with-tpm.nix
  ];

  # How the machine starts. The installer wrote its choice to
  # /etc/nixos/configuration.nix: if the lines starting with `boot.` differ there, use
  # those instead.
  boot.loader = {
    systemd-boot.enable = true;
    systemd-boot.configurationLimit = 10;
    efi.canTouchEfiVariables = true;
  };

  # The NixOS release this machine was first installed with, also in
  # /etc/nixos/configuration.nix. Never change it later, not even after an update.
  system.stateVersion = "26.11";
}
