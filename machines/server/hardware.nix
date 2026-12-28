# Replace this file with the one the installer made for your machine:
#
#   cp /etc/nixos/hardware-configuration.nix machines/server/hardware.nix
#
# It says which disks and drivers the machine has, so another machine's doesn't work.
{
  nixpkgs.hostPlatform = "x86_64-linux";
  assertions = [
    {
      assertion = false;
      message = ''
        machines/server/hardware.nix is still the example. On the machine, run:
          cp /etc/nixos/hardware-configuration.nix machines/server/hardware.nix'';
    }
  ];
}
