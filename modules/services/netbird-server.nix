{
  flake.modules.nixos.netbird-server =
    {
      lib,
      pkgs,
      ...
    }:
    let
      domain = "netbird.schererleander.de";
      url = "https://${domain}";
      listen = "127.0.0.1:8081";
      stunPort = 3478;

      settings = (pkgs.formats.yaml { }).generate "netbird-server.yaml" {
        server = {
          listenAddress = listen;
          exposedAddress = "${url}:443";
          stunPorts = [ stunPort ];
          metricsPort = 9091;
          healthcheckAddress = "127.0.0.1:9001";
          logLevel = "info";
          logFile = "console";
          authSecret = "@AUTH_SECRET@";
          dataDir = "/var/lib/netbird-server";
          disableAnonymousMetrics = true;
          disableGeoliteUpdate = true;
          auth = {
            issuer = "${url}/oauth2";
            signKeyRefreshEnabled = true;
            sessionCookieEncryptionKey = "@COOKIE_KEY@";
            dashboardRedirectURIs = [
              "${url}/nb-auth"
              "${url}/nb-silent-auth"
            ];
            cliRedirectURIs = [ "http://localhost:53000/" ];
          };
          reverseProxy.trustedHTTPProxies = [ "127.0.0.1/32" ];
          store = {
            engine = "sqlite";
            encryptionKey = "@STORE_KEY@";
          };
        };
      };

      prepare = pkgs.writeShellScript "netbird-server-prepare" ''
        set -euo pipefail
        umask 077
        secrets="$STATE_DIRECTORY/secrets"
        mkdir -p "$secrets"
        for name in auth_secret cookie_key store_key; do
          [ -s "$secrets/$name" ] || ${lib.getExe pkgs.openssl} rand -base64 32 > "$secrets/$name"
        done
        install -m 0600 ${settings} "$RUNTIME_DIRECTORY/config.yaml"
        ${lib.getExe pkgs.replace-secret} @AUTH_SECRET@ "$secrets/auth_secret" "$RUNTIME_DIRECTORY/config.yaml"
        ${lib.getExe pkgs.replace-secret} @COOKIE_KEY@ "$secrets/cookie_key" "$RUNTIME_DIRECTORY/config.yaml"
        ${lib.getExe pkgs.replace-secret} @STORE_KEY@ "$secrets/store_key" "$RUNTIME_DIRECTORY/config.yaml"
      '';

      server = pkgs.netbird.override { componentName = "combined"; };
    in
    {
      systemd.services.netbird-server = {
        description = "NetBird combined server (management, signal, relay, STUN, IdP)";
        after = [ "network-online.target" ];
        wants = [ "network-online.target" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          ExecStartPre = prepare;
          ExecStart = "${server}/bin/netbird-server --config /run/netbird-server/config.yaml";
          Restart = "always";
          RestartSec = 5;

          DynamicUser = true;
          StateDirectory = "netbird-server";
          StateDirectoryMode = "0700";
          RuntimeDirectory = "netbird-server";
          RuntimeDirectoryMode = "0700";
          WorkingDirectory = "/var/lib/netbird-server";

          CapabilityBoundingSet = "";
          LockPersonality = true;
          NoNewPrivileges = true;
          PrivateDevices = true;
          PrivateTmp = true;
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectHome = true;
          ProtectHostname = true;
          ProtectKernelLogs = true;
          ProtectKernelModules = true;
          ProtectKernelTunables = true;
          ProtectSystem = "strict";
          RestrictAddressFamilies = [
            "AF_INET"
            "AF_INET6"
            "AF_UNIX"
          ];
          RestrictNamespaces = true;
          RestrictRealtime = true;
          RestrictSUIDSGID = true;
          SystemCallArchitectures = "native";
        };
      };

      services.netbird.server.dashboard = {
        enable = true;
        enableNginx = true;
        inherit domain;
        managementServer = url;
        settings = {
          AUTH_AUTHORITY = "${url}/oauth2";
          AUTH_AUDIENCE = "netbird-dashboard";
          AUTH_CLIENT_ID = "netbird-dashboard";
          AUTH_SUPPORTED_SCOPES = "openid profile email groups";
          AUTH_REDIRECT_URI = "/nb-auth";
          AUTH_SILENT_REDIRECT_URI = "/nb-silent-auth";
        };
      };

      services.nginx.virtualHosts.${domain} = {
        forceSSL = true;
        useACMEHost = "schererleander.de";
        extraConfig = ''
          client_header_timeout 1d;
          client_body_timeout 1d;
        '';
        locations = {
          "~ ^/(relay|ws-proxy/)" = {
            proxyPass = "http://${listen}";
            proxyWebsockets = true;
            extraConfig = "proxy_read_timeout 1d;";
          };
          "~ ^/(signalexchange\\.SignalExchange|management\\.ManagementService)/".extraConfig = ''
            grpc_pass grpc://${listen};
            grpc_read_timeout 1d;
            grpc_send_timeout 1d;
            grpc_socket_keepalive on;
            grpc_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          '';
          "~ ^/(api|oauth2)/".proxyPass = "http://${listen}";
        };
      };

      networking.firewall.allowedUDPPorts = [ stunPort ];
    };
}
