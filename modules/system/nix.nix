{
  flake.modules.nixos.nix = {
    nix = {
      settings.experimental-features = [
        "nix-command"
        "flakes"
      ];
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
      optimise.automatic = true;
    };
  };

  flake.modules.darwin.nix = {
    # Determinate Nix manages the daemon and nix.conf, so nix.gc is unavailable.
    # Its own collector keeps old generations; this deletes them as well.
    nix.enable = false;
    launchd.daemons.nix-gc = {
      command = "/nix/var/nix/profiles/default/bin/nix-collect-garbage --delete-older-than 30d";
      serviceConfig = {
        RunAtLoad = false;
        StartCalendarInterval = [
          {
            Weekday = 0;
            Hour = 4;
            Minute = 0;
          }
        ];
        StandardOutPath = "/var/log/nix-gc.log";
        StandardErrorPath = "/var/log/nix-gc.log";
      };
    };
  };
}
