# home.nix, filled in. The tests use it, and so does CI while the real one is still empty.
{
  user = "alex";
  sshKeys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA example"
  ];
  addresses.server = "192.168.1.2";
  domain = "home.arpa";
  dnsProvider = "cloudflare";
  timeZone = "Europe/London";
}
