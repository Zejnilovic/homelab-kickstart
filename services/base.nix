# What every machine gets: your login, SSH, a firewall, and getting going again by itself.
{
  config,
  home,
  lib,
  pkgs,
  ...
}:
let
  name = config.networking.hostName;
  address = home.addresses.${name} or "";
in
{
  imports = [
    ./https.nix
    ./lists.nix
  ];

  # Clear messages for what is easy to forget.
  assertions = [
    {
      assertion = home.user != "" && home.user != "root";
      message = "home.nix: `user` must be the user you made in the NixOS installer.";
    }
    {
      assertion =
        home.sshKeys != [ ]
        && lib.all (key: builtins.match "(ssh-|ecdsa-|sk-)[^ ]+ AAAA[^ ]+.*" key != null) home.sshKeys;
      message = "home.nix: `sshKeys` needs at least one public key, a line that starts with ssh-ed25519 or similar. Without it nobody can log in over SSH.";
    }
    {
      assertion = builtins.match "([0-9]{1,3}\\.){3}[0-9]{1,3}" address != null;
      message = "home.nix: `addresses.${name}` must be this machine's address on your network, such as 192.168.1.10.";
    }
    {
      assertion = config.sops.secrets == { } || builtins.pathExists ../secrets.yaml;
      message = "This configuration needs secrets. Make them with: nix run .#secrets";
    }
  ];

  time.timeZone = home.timeZone;

  users.users.${home.user} = {
    isNormalUser = true;
    extraGroups = [
      "networkmanager"
      "wheel" # may use sudo
    ];
    openssh.authorizedKeys.keys = home.sshKeys;
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # For working on this repo on the machine itself.
  environment.systemPackages = [ pkgs.gh ]; # signs in to GitHub
  programs.git = {
    enable = true;
    # Lets git use that sign-in. gh offers to set this up itself, but it writes down a path
    # that disappears with the next update.
    config.credential."https://github.com".helper =
      "!/run/current-system/sw/bin/gh auth git-credential";
  };

  # The firewall blocks everything that a file here doesn't open. SSH opens its own port.
  networking = {
    firewall.enable = true;
    networkmanager.enable = true;
  };

  # Caddy answers for all web pages, over HTTPS, and passes them on to the apps. The apps
  # themselves can't be reached from the network. It runs where there is a page to serve.
  services.caddy = {
    enable = config.services.caddy.virtualHosts != { };
    # Don't try to make this machine itself trust the certificates for home.arpa.
    globalConfig = "skip_install_trust";
  };
  networking.firewall.allowedTCPPorts = lib.mkIf config.services.caddy.enable [
    80
    443
  ];

  # Nobody sits at a server, so it has to get going again alone. If it freezes, a timer in
  # the hardware restarts it after a minute; after a kernel crash it restarts by itself; and
  # a disk that is missing doesn't make it wait for someone at the keyboard.
  systemd.settings.Manager.RuntimeWatchdogSec = "60s";
  systemd.enableEmergencyMode = false;
  boot.kernelParams = [ "panic=10" ]; # seconds

  nix = {
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Every week, remove versions of the system that are older than a month.
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  # Where the machine finds the key to secrets.yaml. The key is never in this repo.
  sops = {
    defaultSopsFile = ../secrets.yaml;
    age.keyFile = "/var/lib/sops-nix/key.txt";
    # Only that key, not also the ones for SSH.
    age.sshKeyPaths = [ ];
    gnupg.sshKeyPaths = [ ];
  };
}
