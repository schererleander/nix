{
  flake.modules.nixos.netbird = {
    services.netbird.clients.default = {
      port = 51820;
      name = "netbird";
      interface = "wt0";
      # Runs as the netbird user; members of its group can use the CLI and tray.
      hardened = true;
      # dnscrypt-proxy owns resolv.conf; reach peers by their NetBird IP.
      config.DisableDNS = true;
    };

    networking.firewall.trustedInterfaces = [ "wt0" ];
  };
}
