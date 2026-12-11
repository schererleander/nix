let
  lighthouse = "10.42.42.1";
  staticHostMap.${lighthouse} = [ "schererleander.de:4242" ];
  allowMesh = [
    {
      port = "any";
      proto = "any";
      host = "any";
    }
  ];
  allowPeers =
    map
      (cidr: {
        port = "any";
        proto = "any";
        inherit cidr;
      })
      [
        "10.42.42.2/31"
        "10.42.42.4/30"
        "10.42.42.8/29"
        "10.42.42.16/28"
        "10.42.42.32/27"
        "10.42.42.64/26"
        "10.42.42.128/25"
      ];
in
{
  flake.modules.darwin.lilith =
    { config, pkgs, ... }:
    let
      ca = config.sops.secrets."nebula/ca.crt".path;
      cert = config.sops.secrets."nebula/host.crt".path;
      key = config.sops.secrets."nebula/host.key".path;
      settings = (pkgs.formats.yaml { }).generate "nebula-mesh.yml" {
        pki = {
          inherit ca cert key;
        };
        static_host_map = staticHostMap;
        lighthouse = {
          am_lighthouse = false;
          hosts = [ lighthouse ];
        };
        relay = {
          use_relays = true;
          relays = [ lighthouse ];
        };
        listen = {
          host = "0.0.0.0";
          port = 4242;
        };
        punchy.punch = true;
        firewall = {
          inbound = allowPeers;
          outbound = allowMesh;
        };
      };
      start = pkgs.writeShellScript "nebula-mesh-start" ''
        # SOPS installs secrets in a separate launchd job at boot.
        while [ ! -r ${ca} ] || [ ! -r ${cert} ] || [ ! -r ${key} ]; do
          /bin/sleep 2
        done
        exec ${pkgs.nebula}/bin/nebula -config ${settings}
      '';
    in
    {
      environment.systemPackages = [ pkgs.nebula ];
      launchd.daemons.nebula-mesh.serviceConfig = {
        Disabled = false;
        ProgramArguments = [
          "/bin/sh"
          "${start}"
        ];
        RunAtLoad = true;
        KeepAlive = true;
        ThrottleInterval = 10;
        StandardOutPath = "/var/log/nebula-mesh.log";
        StandardErrorPath = "/var/log/nebula-mesh.log";
      };
    };
}
