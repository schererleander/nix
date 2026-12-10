{
  flake.modules.nixos.plymouth =
    { pkgs, ... }:
    {
      boot = {
        kernelParams = [ "quiet" ];
        loader.systemd-boot.consoleMode = "max";
        plymouth = {
          enable = true;
          theme = "breeze";
          themePackages = with pkgs; [
            kdePackages.breeze-plymouth
          ];
        };
      };
    };
}
