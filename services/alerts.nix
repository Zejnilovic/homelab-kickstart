# A message on your phone when something on this machine fails, a backup or a disk included,
# and when you haven't updated it for two months.
# It uses the free app ntfy, https://ntfy.sh, which needs no account.
#
# Needs: a secret (`nix run .#secrets`). Set up your phone: docs/alerts.md.
#
# It can't tell you that the machine is off, as it runs on it: docs/alerts.md has ways to
# watch it from outside. The messages go through ntfy.sh, so they hold only the machine's and
# the service's name, or the age of its packages.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Services whose failure doesn't matter to you.
  ignored = [
    # NetworkManager's Wi-Fi part. On some machines it crashes once at every start.
    "wpa_supplicant"
  ];

  # Remind you when the packages are older than this.
  maxAgeInDays = 60;

  # Whoever knows the topic's name can read the messages, so it is a made-up one.
  topic = config.sops.secrets."random/alerts-topic".path;

  sendAlert = pkgs.writeShellApplication {
    name = "send-alert";
    runtimeInputs = [ pkgs.curl ];
    text = ''
      # The address goes through a file, not an argument, which every user here can see.
      curl -sS --fail --max-time 10 --retry 10 --retry-delay 30 --retry-all-errors -o /dev/null \
        -H "Title: Problem on ${config.networking.hostName}" --data-raw "$2" \
        --config <(printf 'url = "https://ntfy.sh/%s"' "$(<"$1")")
    '';
  };
in
{
  sops.secrets."random/alerts-topic" = { };

  systemd = {
    # Adds "tell me when it fails" to every service, also to those you add later.
    packages = [
      (pkgs.runCommand "alert-on-failure" { } ''
        mkdir -p $out/etc/systemd/system/service.d
        cd $out/etc/systemd/system
        printf '[Unit]\nOnFailure=send-alert@%%n.service\n' >service.d/alert.conf
        # An empty file of the same name takes its place. send-alert itself has one too, or an
        # alert that fails would send alerts about that.
        for service in send-alert@ ${toString ignored}; do
          mkdir "$service.service.d"
          touch "$service.service.d/alert.conf"
        done
      '')
    ];
    services."send-alert@" = {
      description = "Tell your phone that %i failed";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      # One message an hour for each service, not one for every crash.
      startLimitBurst = 1;
      startLimitIntervalSec = 3600;
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        LoadCredential = "topic:${topic}";
        ExecStart = "${lib.getExe sendAlert} %d/topic '%i failed.'";
      };
    };

    # Nothing updates by itself, so this looks every Saturday, and repeats until you update.
    services.update-reminder = {
      description = "Remind you to update";
      startAt = "Sat 10:00";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        LoadCredential = "topic:${topic}";
      };
      # The version has the date of the packages in the middle: 26.11.20261223.a70507a
      script = ''
        version="${config.system.nixos.version}"
        if ! [[ "$version" =~ \.([0-9]{8})\. ]]; then
          echo "There is no date in the version $version." >&2
          exit 1
        fi
        packages="$(date --date "''${BASH_REMATCH[1]}" +%F)"
        age=$((($(date +%s) - $(date --date "$packages" +%s)) / 86400))
        echo "The packages are from $packages, $age days old."
        if [ "$age" -gt ${toString maxAgeInDays} ]; then
          ${lib.getExe sendAlert} "$CREDENTIALS_DIRECTORY/topic" \
            "The packages are from $packages. Time to update: docs/updates.md"
        fi
      '';
    };
    # If the machine was off then, as soon as it is on.
    timers.update-reminder.timerConfig.Persistent = true;
  };

  # Watches the disks' own health data. It hands over its message as if to a mail program.
  services.smartd = {
    enable = true;
    notifications.mail = {
      enable = true;
      mailer = toString (
        pkgs.writeShellScript "smartd-alert" ''
          exec ${lib.getExe sendAlert} ${topic} "Disk: $SMARTD_MESSAGE"
        ''
      );
    };
  };
}
