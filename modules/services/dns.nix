let
  common = {
    listen_addresses = [ "127.0.0.1:53" ];
    bootstrap_resolvers = [
      "9.9.9.9:53"
      "1.1.1.1:53"
    ];
    ignore_system_dns = true;
  };
in
{
  flake.modules.nixos.dns = {
    services.dnscrypt-proxy = {
      enable = true;
      # The module's upstream defaults supply the public resolver list.
      settings = common // {
        server_names = [
          "mullvad-doh"
          "cloudflare"
        ];
        ipv6_servers = true;
        block_ipv6 = false;
        require_dnssec = true;
        require_nolog = true;
        require_nofilter = true;
      };
    };
    # The Mullvad module enables resolved by default, which would bypass the proxy setup.
    services.resolved.enable = false;
    networking = {
      nameservers = [ "127.0.0.1" ];
      networkmanager.dns = "none";
    };
  };

  flake.modules.darwin.dns =
    { lib, ... }:
    {
      services.dnscrypt-proxy = {
        enable = true;
        settings = common // {
          server_names = [
            "mullvad-doh"
            "quad9-doh-ip4-port443-filter-pri"
          ];
          static = {
            mullvad-doh.stamp = "sdns://AgcAAAAAAAAACzE5NC4yNDIuMi4yoIxQM5c__k_x7wqpKYT8kygbp6knjvi_ZBImuJjRDU50oDadHPhY4wnAKqKCTDdj4SwFl14DKRv_K7RiVnvL6T8hIDLtuxHMJY--M8LNJKFJJw8L5vRG9XJks70cJbmFMycuD2Rucy5tdWxsdmFkLm5ldAovZG5zLXF1ZXJ5";
            quad9-doh-ip4-port443-filter-pri.stamp = "sdns://AgMAAAAAAAAABzkuOS45LjkgsBkgdEu7dsmrBT4B4Ht-BQ5HPSD3n3vqQ1-v5DydJC8SZG5zOS5xdWFkOS5uZXQ6NDQzCi9kbnMtcXVlcnk";
          };
        };
      };

      users.users._dnscrypt-proxy.home = lib.mkForce "/private/var/lib/dnscrypt-proxy";

      launchd.daemons.dnscrypt-proxy.serviceConfig = {
        UserName = lib.mkForce null;
        GroupName = lib.mkForce null;
      };

      networking = {
        dns = [ "127.0.0.1" ];
        knownNetworkServices = [
          "Wi-Fi"
          "Thunderbolt Bridge"
        ];
      };
    };
}
