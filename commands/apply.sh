# Builds a machine's configuration from this repo and switches the machine to it.
#
#   nix run .#apply            this machine
#   nix run .#apply server     the machine from machines/server, over SSH if it is another one
#
# The old version stays available: docs/undo.md.

fail() {
  echo >&2
  printf '%s\n' "$@" >&2
  exit 1
}

cd "$(git rev-parse --show-toplevel)"
machine="${1:-$(hostname)}"

if [ ! -d "machines/$machine" ]; then
  known="$(cd machines && echo *)"
  fail "There is no folder machines/$machine. Name one of these: $known" \
    "For example: nix run .#apply ${known%% *}"
fi

# Nix sees only files that git knows about.
git add --intent-to-add .

from_home() { nix eval --raw --file home.nix "$1"; }
user="$(from_home user)"
address="$(from_home "addresses.\"$machine\"")" ||
  fail "home.nix has no address for $machine. Add it to \`addresses\`."

flags=(switch --flake ".#$machine" --elevate=sudo)
if [ "$machine" = "$(hostname)" ] || { [ "$(uname)" = Linux ] && ip -4 -oneline address | grep -qF " $address/"; }; then
  echo "Switching this machine to machines/$machine."
  # NixOS removes the password of a user that is no longer in the configuration.
  if [ -n "$user" ] && ! id "$user" >/dev/null 2>&1; then
    fail "home.nix has the user \"$user\", but this machine has no such user." \
      "Use the one you made in the installer, or you couldn't log in any more."
  fi
else
  echo "Switching $machine, at $address, over SSH. If you are on $machine itself, its address in home.nix is wrong."
  # Its sudo password, asked for once.
  flags+=(--target-host "$user@$address" --build-host "$user@$address" --ask-elevate-password)
fi

nixos-rebuild "${flags[@]}"

# If the house's DNS is on this machine, find out now whether it still works, not later.
if [ "$(nix eval --json ".#nixosConfigurations.$machine.config.services.adguardhome.enable")" = true ]; then
  start="start.$(from_home domain)"
  for _ in 1 2 3 4 5 6 7 8 9 10; do
    if dig +short +time=2 +tries=1 "@$address" example.com | grep -q '^[0-9]'; then
      echo "Done. DNS works. Your start page: https://$start"
      exit 0
    fi
    sleep 2
  done
  fail "The switch worked, but the DNS server at $address doesn't find example.com." \
    "Is the machine on the internet? To go back to the version before, on $machine:" \
    "  sudo nixos-rebuild switch --rollback"
fi
echo "Done."
