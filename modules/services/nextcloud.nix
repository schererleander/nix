{
  flake.modules.nixos.nextcloud =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      logFile = "${config.services.nextcloud.datadir}/data/nextcloud.log";
    in
    {
      services.nextcloud = {
        enable = true;
        package = pkgs.nextcloud35;
        phpPackage = pkgs.php84;
        hostName = "cloud.schererleander.de";
        https = true;
        database.createLocally = true;
        maxUploadSize = "16G";
        config = {
          dbtype = "mysql";
        };
        secretFile = config.sops.secrets."nextcloud-secrets".path;
        settings = {
          maintenance_window_start = 2; # 02:00
          default_phone_region = "de";
          overwriteProtocol = "https";
          logtimezone = config.time.timeZone;
          log_type = "file";
          logfile = logFile;
          mail_smtpmode = "null";
        };
        phpOptions = {
          "opcache.interned_strings_buffer" = "32";
          memory_limit = lib.mkForce "512M";
        };
        # Reduce memory usage
        poolSettings = {
          "pm" = "ondemand";
          "pm.max_children" = "3";
          "pm.process_idle_timeout" = "10s";
          "pm.max_requests" = "500";
          "pm.status_path" = "/status";
        };
      };

      # Reduce memory usage
      services.mysql.settings.mysqld = {
        innodb_buffer_pool_size = "128M";
        innodb_log_buffer_size = "8M";
        key_buffer_size = "8M";
        max_connections = "20";
        table_open_cache = "32";
        performance_schema = "OFF";
        innodb_log_file_size = "256M";
        slow_query_log = 1;
        long_query_time = 2;
      };

      systemd.tmpfiles.rules = [ "f ${logFile} 0640 nextcloud nextcloud -" ];

      services.nginx.virtualHosts.${config.services.nextcloud.hostName} = {
        forceSSL = true;
        useACMEHost = "schererleander.de";
        quic = true;
        extraConfig = ''
          add_header Strict-Transport-Security $hsts_header;
          add_header Alt-Svc 'h3=":443"; ma=86400' always;
        '';
      };

      services.borgbackup.jobs.nextcloud = {
        paths = [
          "/var/lib/nextcloud"
          "/var/lib/backup/nextcloud/db"
        ];
        repo = "$BORG_REPO";
        encryption.mode = "none";
        user = "root";
        group = "root";
        environment = {
          BORG_RSH = "ssh -i ${
            config.sops.secrets."borgbase_ssh_key".path
          } -o StrictHostKeyChecking=accept-new";
          TMPDIR = "/var/tmp";
        };
        extraCreateArgs = [
          "--info"
          "--stats"
        ];
        compression = "auto,lzma";
        startAt = "daily";
        prune.keep = {
          daily = 7;
          weekly = 4;
          monthly = 6;
        };
        readWritePaths = [
          "/var/lib/backup"
          "/var/lib/nextcloud"
        ];
        preHook = ''
          set -euo pipefail
          BORG_REPO="$(cat ${config.sops.secrets."borg_nextcloud_repo".path})"
          export BORG_REPO

          ${pkgs.coreutils}/bin/install -d -m 0750 -o root -g root /var/lib/backup/nextcloud/db

          # Freeze files and database until the archive is written.
          ${lib.getExe config.services.nextcloud.occ} maintenance:mode --on

          ${pkgs.mariadb.client}/bin/mariadb-dump --single-transaction --quick --lock-tables=false --databases nextcloud \
            | ${pkgs.gzip}/bin/gzip -c > "/var/lib/backup/nextcloud/db/nextcloud-$(date +%F-%H%M%S).sql.gz"

          # Delete local dump files older than 14 days.
          ${pkgs.findutils}/bin/find /var/lib/backup/nextcloud/db -type f -name "*.sql.gz" -mtime +14 -delete || true
        '';
        # Prune and compact do not need the site offline.
        postCreate = ''
          ${lib.getExe config.services.nextcloud.occ} maintenance:mode --off
        '';
        # Runs on every exit, so a failed dump or upload never leaves the site offline.
        postHook = ''
          ${lib.getExe config.services.nextcloud.occ} maintenance:mode --off || true
        '';
      };

      services.fail2ban = {
        enable = true;
        bantime = lib.mkDefault "1h";
        jails.nextcloud = {
          enabled = true;
          settings = {
            backend = "auto";
            logpath = logFile;
            port = 443;
            protocol = "tcp,udp";
            filter = "nextcloud";
            maxretry = 3;
            findtime = 43200;
          };
        };
      };

      environment.etc."fail2ban/filter.d/nextcloud.local".text = lib.mkDefault (
        lib.mkAfter ''
          [Definition]
          _groupsre = (?:(?:,?\s*"\w+":(?:"[^"]+"|\w+))*)
          failregex = ^\{%(_groupsre)s,?\s*"remoteAddr":"<HOST>"%(_groupsre)s,?\s*"message":"Login failed:
                        ^\{%(_groupsre)s,?\s*"remoteAddr":"<HOST>"%(_groupsre)s,?\s*"message":"Trusted domain error.
          datepattern = ,?\s*"time"\s*:\s*"%%Y-%%m-%%d[T ]%%H:%%M:%%S(%%z)?"
        ''
      );
    };
}
