{
  flake.nixosModules.synologyBackup =
    { config, pkgs, ... }:
    let
      hostName = config.networking.hostName;
      username = config.dotfiles.username;
      backupSecrets = "/var/lib/restic-synology";
      backupSsh = "${pkgs.openssh}/bin/ssh -F ${backupSecrets}/ssh_config synology-backup -s sftp";
    in
    {
      services.restic.backups.synology-home = {
        repository = "sftp:synology-backup:/home/Drive/Backup/${hostName}";
        passwordFile = "${backupSecrets}/password";
        paths = [ "/home/${username}" ];
        exclude = [
          "/home/${username}/.cache"
          "/home/${username}/.local/share/Trash"
          "/home/${username}/.local/share/Steam/steamapps"
          "node_modules"
        ];
        extraBackupArgs = [ "--one-file-system" ];
        extraOptions = [ "sftp.command='${backupSsh}'" ];
        timerConfig = {
          OnCalendar = "*-*-* 20:00:00";
          RandomizedDelaySec = "30m";
          Persistent = true;
        };
        pruneOpts = [
          "--host ${hostName}"
          "--path /home/${username}"
          "--keep-daily 7"
          "--keep-weekly 4"
          "--keep-monthly 6"
        ];
        runCheck = true;
      };

      # Setup must verify a restore before scheduled backups may run.
      systemd.services.restic-backups-synology-home = {
        unitConfig.ConditionPathExists = [
          "${backupSecrets}/ready"
          "${backupSecrets}/password"
          "${backupSecrets}/id_ed25519"
          "${backupSecrets}/ssh_config"
          "${backupSecrets}/known_hosts"
        ];
        serviceConfig = {
          Nice = 10;
          IOSchedulingClass = "idle";
          TimeoutStartSec = "6h";
        };
      };
    };
}
