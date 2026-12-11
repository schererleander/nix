{
  flake.modules.nixos.openssh =
    { lib, ... }:
    {
      services.openssh = {
        enable = true;
        settings = {
          AllowTcpForwarding = false;
          AllowAgentForwarding = false;
          PasswordAuthentication = false;
          PermitRootLogin = "no";
        };
      };

      services.fail2ban = {
        enable = true;
        bantime = lib.mkDefault "1h";
        jails.sshd.settings.maxretry = 4;
      };
    };
}
