{
  flake.modules.nixos.adam =
    {
      lib,
      pkgs,
      ...
    }:
    {
      networking.hostName = "adam";
      boot = {
        # 6.18 LTS: RX 9070 XT fails to resume on 7.x (drm/amd#6178)
        kernelPackages = pkgs.linuxPackages_6_18;
        kernelParams = [ "amd_pstate=active" ];
        kernelModules = [
          "amdgpu"
          "ntsync"
        ];
        loader = {
          timeout = 0;
          systemd-boot.enable = lib.mkForce false;
          efi.canTouchEfiVariables = true;
        };
        lanzaboote = {
          enable = true;
          pkiBundle = "/var/lib/sbctl";
        };
      };

      systemd.services.NetworkManager-wait-online.enable = false;
      programs.zsh.enable = true;

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };

      users.users.schererleander = {
        isNormalUser = true;
        shell = pkgs.zsh;
        extraGroups = [
          "wheel"
          "networkmanager"
          "video"
          "input"
          "fuse"
        ];
      };

      environment.systemPackages = [
        pkgs.ida-pro
        pkgs.longshot
        pkgs.fsr4-vk
        pkgs.sbctl
      ];

      # Garbage collection must not delete installers that cannot be downloaded again.
      system.extraDependencies = pkgs.ida-pro.manualSources;

      hardware.enableRedistributableFirmware = true;

      nixpkgs.hostPlatform = "x86_64-linux";
      system.stateVersion = "25.11";
    };
}
