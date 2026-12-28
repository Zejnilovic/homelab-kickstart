# Makes the secrets that your configuration needs, and keeps them encrypted in secrets.yaml.
#
#   nix run .#secrets          add what is missing: it makes up passwords and asks for the rest
#   nix run .#secrets edit     look at or change them, in an editor
#   nix run .#secrets new-key  replace the key, for example because someone may have seen it
#
# More: docs/secrets.md.

fail() {
  echo >&2
  printf '%s\n' "$@" >&2
  exit 1
}

action="${1:-add}"
case "$action" in
add | edit | new-key) ;;
*) fail "Unknown: $action. Use one of: nix run .#secrets, nix run .#secrets edit, nix run .#secrets new-key" ;;
esac
[ "$(uname)" = Linux ] || fail "Run this on your server: the key to the secrets is there."

cd "$(git rev-parse --show-toplevel)"
file=secrets.yaml
key=/var/lib/sops-nix/key.txt

# Writes what it is given to a file that only root can read.
save_as_root() {
  # shellcheck disable=SC2016 # the inner shell fills in $1
  sudo sh -c 'umask 077 && mkdir -p "$(dirname "$1")" && cat >"$1"' sh "$1"
}

new_key=false
if ! sudo test -e "$key"; then
  if [ -e "$file" ]; then
    fail "This machine doesn't have the key to $file." \
      "Copy $key from your first machine, or from your password manager: docs/secrets.md."
  fi
  made="$(age-keygen 2>/dev/null)"
  save_as_root "$key" <<<"$made"
  new_key=true
fi
SOPS_AGE_KEY="$(sudo cat "$key")"
export SOPS_AGE_KEY

if [ "$action" != add ] && [ ! -e "$file" ]; then
  fail "There are no secrets yet. Run this first: nix run .#secrets"
fi

if [ "$action" = edit ]; then
  EDITOR="${EDITOR:-nano}" exec sops edit "$file"
fi

if [ "$action" = new-key ]; then
  made="$(age-keygen 2>/dev/null)"
  # Saved before it is used, and the old one is kept, so that nothing is lost halfway.
  save_as_root "$key.new" <<<"$made"
  sops rotate --in-place --add-age "$(age-keygen -y <<<"$made")" \
    --rm-age "$(age-keygen -y <<<"$SOPS_AGE_KEY")" "$file"
  sudo mv "$key" "$key.old"
  sudo mv "$key.new" "$key"
  echo "$file now needs the new key, $key. The old one is in $key.old."
  echo "You aren't done yet: docs/secrets.md, \"Someone may have seen the key\", has the next steps."
  exit 0
fi

if [ ! -e "$file" ]; then
  echo 'about_unencrypted: Made by "nix run .#secrets". The values are encrypted.' |
    sops encrypt --age "$(age-keygen -y <<<"$SOPS_AGE_KEY")" \
      --input-type yaml --output-type yaml --filename-override "$file" --output "$file"
fi
git add --intent-to-add .

# Every secret that some machine's configuration mentions.
needed="$(nix eval --json .#nixosConfigurations --apply \
  'machines: builtins.concatMap (machine: builtins.attrNames machine.config.sops.secrets) (builtins.attrValues machines)' |
  jq -r 'unique[]')"

added=0
for name in $needed; do
  # random/backup-password becomes ["random"]["backup-password"]
  path="$(jq -rn --arg name "$name" '$name | split("/") | map("[" + tojson + "]") | join("")')"
  if [ "$(yq ".$path" "$file")" != null ]; then
    continue
  fi
  case "$name" in
  random/*)
    value="$(openssl rand -hex 32)"
    echo "$name: made up"
    ;;
  *)
    case "$name" in
    acme/environment) echo "The access token for your domain's DNS, as NAME=value: docs/https.md" ;;
    backup/repository) echo "Where the backups go, such as /mnt/usb/backup: docs/backup.md" ;;
    esac
    # -s: don't show it while it is typed.
    read -rsp "$name: " value
    echo
    [ -n "$value" ] || fail "Nothing entered. Run it again when you have it; the others are saved."
    ;;
  esac
  printf '%s' "$value" | jq -Rs . | sops set --value-stdin "$file" "$path"
  added=$((added + 1))
done

echo "$added new secrets in $file."
if $new_key; then
  echo
  printf '%s\n' \
    "IMPORTANT: save the key to your secrets in your password manager now. If this machine's" \
    "disk dies, you can't read your backups without it. This shows it:" \
    "  sudo cat $key"
fi
