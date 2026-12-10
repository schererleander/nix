{ inputs, ... }:
{
  flake.modules.nixos.git-server =
    {
      config,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.self.modules.nixos.git ];

      users.users.git = {
        isSystemUser = true;
        group = "git";
        home = "/var/lib/git-server";
        createHome = true;
        shell = "${pkgs.git}/bin/git-shell";
      };
      users.groups.git = { };

      systemd.services.github-mirror = {
        description = "Mirror GitHub repositories";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        script = ''
          set -euo pipefail

          cd /var/lib/git-server

          WORK_DIR="$(${pkgs.coreutils}/bin/mktemp -d)"
          API_DATA="$WORK_DIR/repos.json"
          REPO_NAMES="$WORK_DIR/names"
          trap '${pkgs.coreutils}/bin/rm -rf -- "$WORK_DIR"' EXIT

          # Collect every page before updating or deleting any mirrors.
          for ((PAGE = 1; ; PAGE++)); do
            PAGE_DATA="$WORK_DIR/page-$PAGE.json"
            ${pkgs.curl}/bin/curl -fsS \
              "https://api.github.com/users/schererleander/repos?per_page=100&page=$PAGE" \
              > "$PAGE_DATA"

            PAGE_SIZE="$(${pkgs.jq}/bin/jq -er '
              if type == "array" then length
              else error("Expected a GitHub repository array") end
            ' "$PAGE_DATA")"
            [ "$PAGE_SIZE" -eq 100 ] || break
          done

          ${pkgs.jq}/bin/jq -s 'add' "$WORK_DIR"/page-*.json > "$API_DATA"

          ${pkgs.jq}/bin/jq -r '.[].name' "$API_DATA" > "$REPO_NAMES"

          # An empty list would delete every mirror below.
          if [ ! -s "$REPO_NAMES" ]; then
            echo "GitHub returned no repositories; keeping existing mirrors" >&2
            exit 1
          fi

          ${pkgs.jq}/bin/jq -r '
            .[]
            | [
                .clone_url,
                (.description // "Unnamed repository")
              ]
            | @tsv
          ' "$API_DATA" |
          while IFS=$'\t' read -r REPO_URL REPO_DESC; do
            REPO_NAME="$(${pkgs.coreutils}/bin/basename -s .git "$REPO_URL")"
            TARGET_DIR="$REPO_NAME.git"

            if [ -d "$TARGET_DIR" ]; then
              echo "Updating $REPO_NAME"
              ${pkgs.git}/bin/git -C "$TARGET_DIR" fetch --prune origin
            else
              echo "Cloning $REPO_NAME"
              ${pkgs.git}/bin/git clone --mirror "$REPO_URL" "$TARGET_DIR"
            fi

            echo "$REPO_DESC" > "$TARGET_DIR/description"
          done

          for TARGET_DIR in *.git; do
            [ -d "$TARGET_DIR" ] || continue

            REPO_NAME="''${TARGET_DIR%.git}"

            if ! ${pkgs.gnugrep}/bin/grep -Fxq "$REPO_NAME" "$REPO_NAMES"; then
              echo "Deleting $REPO_NAME"
              ${pkgs.coreutils}/bin/rm -rf -- "$TARGET_DIR"
            fi
          done
        '';
        serviceConfig = {
          Type = "oneshot";
          User = "git";
          Group = "git";

          CapabilityBoundingSet = "";
          ProtectSystem = "strict";
          ProtectHome = true;
          PrivateTmp = true;
          ReadWritePaths = "/var/lib/git-server";
        };
      };

      systemd.timers.github-mirror = {
        description = "Timer to mirror GitHub repositories";
        wantedBy = [ "timers.target" ];
        timerConfig = {
          OnCalendar = "hourly";
          Persistent = true;
        };
      };

      services.borgbackup.jobs.git = {
        paths = [
          "/var/lib/git-server"
        ];
        repo = "$BORG_REPO";
        encryption.mode = "none";
        environment = {
          BORG_RSH = "ssh -i ${
            config.sops.secrets."borgbase_ssh_key".path
          } -o StrictHostKeyChecking=accept-new";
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
        preHook = ''
          set -euo pipefail
          BORG_REPO="$(cat ${config.sops.secrets."borg_git_repo".path})"
          export BORG_REPO
        '';
      };
    };
}
