# Start here. This file describes your home; every machine reads it.
# Fill in the empty values. If you forget one, the build stops and tells you which.
{
  # The name you log in with on the machine: the user you made in the NixOS installer.
  user = "";

  # The public SSH keys that may log in. On your laptop, `cat ~/.ssh/id_ed25519.pub`
  # prints yours. If that file doesn't exist, `ssh-keygen -t ed25519` makes it.
  # Passwords don't work over SSH, only at the machine's own keyboard.
  sshKeys = [
    # "ssh-ed25519 AAAA... me@laptop"
  ];

  # Every folder in machines/ needs its address on your home network here. Tell your
  # router to always give the machine this address: docs/router.md.
  addresses = {
    server = ""; # for example "192.168.1.10"
  };

  # The apps get names under this domain, such as recipes.home.arpa.
  # home.arpa works at once, without buying anything, but browsers warn about its
  # certificate. With a domain of your own they don't: docs/https.md.
  domain = "home.arpa";

  # Only for a domain of your own: the company that runs its DNS, by its code in
  # https://go-acme.github.io/lego/dns/
  dnsProvider = "cloudflare";

  # https://en.wikipedia.org/wiki/List_of_tz_database_time_zones
  timeZone = "Europe/London";
}
