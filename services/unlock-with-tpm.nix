# Unlocks an encrypted disk by itself at start-up, with the machine's TPM chip, and turns on
# Secure Boot, without which the chip would hand out the key to anyone.
#
# Read docs/disk-encryption.md first. It helps you decide whether you want this at all, and
# has the steps by hand that this file can't do. Switching this on without them leaves you
# typing the passphrase at every start, but breaks nothing.
#
# Needs: a disk that was encrypted in the NixOS installer, without swap; UEFI; a TPM 2 chip.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  # Each encrypted disk gets these settings.
  options.boot.initrd.luks.devices = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        config.crypttabExtraOpts = [
          # Ask the chip for the key; if that fails, ask for the passphrase.
          "tpm2-device=auto"
          # Afterwards, make the chip refuse until the next start. Otherwise someone could put
          # in a disk of their own and ask it for this one's key.
          "tpm2-measure-pcr=yes"
        ];
      }
    );
  };

  config = {
    assertions = [
      {
        assertion = lib.length (lib.attrNames config.boot.initrd.luks.devices) == 1;
        message = "services/unlock-with-tpm.nix needs exactly one encrypted disk in hardware.nix: docs/disk-encryption.md.";
      }
    ];

    boot = {
      # tpm2-measure-pcr does nothing without this.
      kernelParams = [ "systemd.tpm2_measured_os=1" ];

      # The boot loader Limine instead of systemd-boot, because it can sign what it starts. It
      # makes its own signing keys, in /var/lib/sbctl.
      loader = {
        systemd-boot.enable = lib.mkForce false;
        limine = {
          enable = true;
          maxGenerations = 5; # /boot is small
          secureBoot = {
            enable = true;
            autoGenerateKeys = true;
            autoEnrollKeys.enable = true;
          };
        };
      };
    };

    environment.systemPackages = [ pkgs.sbctl ];
  };
}
