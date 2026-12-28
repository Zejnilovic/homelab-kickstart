# Backs up your apps' data every night, encrypted, with restic. https://restic.net
#
# Do this before an app holds something you'd miss. docs/backup.md says where to send the
# backups, how to check them and how to get your data back.
#
# Needs: a disk or another computer to put them on, and secrets (`nix run .#secrets`).
# Import it on every machine that has apps. Apps say what to copy, with `backup`.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  folders = toString (lib.attrNames config.backup);
  services = toString (lib.unique (lib.concatLists (lib.attrValues config.backup)));
in
{
  sops.secrets = {
    # Without it nobody can read the backups, you included.
    "random/backup-password" = { };
    "backup/repository" = { };
  };

  # A database copied while its app writes to it can be broken. So the apps stop for the few
  # seconds it takes to copy their folders to /var/lib/backup, and start again even if that
  # fails. Sending the copy away can take longer, but by then they are running.
  systemd.services.backup-copy = {
    path = [ pkgs.rsync ];
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "backup";
      StateDirectoryMode = "0700";
    };
    script = lib.optionalString (config.backup != { }) ''
      trap 'systemctl start ${services}' EXIT
      systemctl stop ${services}
      for app in ${folders}; do
        rsync --archive --delete "/var/lib/$app/" "$STATE_DIRECTORY/$app/"
      done
    '';
  };

  # The command `restic-home` works with these backups: docs/backup.md.
  services.restic.backups.home = {
    initialize = true;
    passwordFile = config.sops.secrets."random/backup-password".path;
    repositoryFile = config.sops.secrets."backup/repository".path;
    paths = [ "/var/lib/backup" ];
    # If another machine is using the same place right now, wait for it.
    extraBackupArgs = [ "--retry-lock 1h" ];
    timerConfig = {
      OnCalendar = "03:30";
      Persistent = true; # if the machine was off then, as soon as it is on
    };
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 12"
      "--retry-lock 1h"
    ];
  };
  systemd.services.restic-backups-home = {
    requires = [ "backup-copy.service" ];
    after = [ "backup-copy.service" ];
    serviceConfig.MemoryMax = "1G";
  };
}
