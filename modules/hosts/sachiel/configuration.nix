{
  flake.modules.nixos.sachiel =
    {
      config,
      pkgs,
      ...
    }:
    {
      boot.tmp.cleanOnBoot = true;
      boot.loader.grub.configurationLimit = 2;
      zramSwap.enable = true;

      services.openssh.ports = [ 8693 ];

      swapDevices = [
        {
          device = "/var/swapfile";
          size = 4096;
        }
      ];

      networking = {
        hostName = "sachiel";
        domain = "schererleander.de";
      };

      time.timeZone = "UTC";

      # Follows main, after the nightly backups. Kernel updates need a manual reboot.
      system.autoUpgrade = {
        enable = true;
        flake = "github:schererleander/nix";
        dates = "Mon 04:30";
        allowReboot = false;
      };

      users.users.root.hashedPassword = "!";
      users.mutableUsers = false;
      users.users.administrator = {
        isNormalUser = true;
        hashedPasswordFile = config.sops.secrets.administrator_password.path;
        extraGroups = [ "wheel" ];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPvlkqlvY4+0o7UIGnFnnRw0HeBq5v7wYJ3kY3teXxxl vps"
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINL+r0l2i07pl9V9iiGqw5e2f/QAcrMhuraA25HavdNT github-deploy"
        ];
      };

      environment.systemPackages = with pkgs; [
        git
        gnutar
        gzip
        zoxide
        neovim
        htop
      ];

      nixpkgs.hostPlatform = "x86_64-linux";
      system.stateVersion = "25.05";
    };
}
