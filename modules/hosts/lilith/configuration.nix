{
  flake.modules.darwin.lilith =
    let
      username = "schererleander";
    in
    {
      networking.hostName = "lilith";

      users.users.${username}.home = "/Users/${username}";

      system.primaryUser = username;
      system.defaults = {
        dock = {
          autohide = true;
          largesize = 48;
          show-recents = false;
        };
        WindowManager.EnableStandardClickToShowDesktop = false;
        finder = {
          _FXShowPosixPathInTitle = true;
          _FXSortFoldersFirst = true;
        };
        controlcenter = {
          Display = false;
          FocusModes = false;
          Sound = false;
        };
        loginwindow.GuestEnabled = false;
      };

      homebrew = {
        enable = true;
        casks = [
          "mullvad-vpn"
          "nextcloud"
          "zulu@21"
          "zulu@25"
          "zulu@26"
        ];
        greedyCasks = true;
        masApps = {
          "AdGuard Mini" = 1440147259;
          "Goodnotes: KI-Notizen, PDF" = 1444383602;
          "WhatsApp Messenger" = 310633997;
        };
        onActivation = {
          autoUpdate = true;
          upgrade = true;
          cleanup = "zap";
        };
      };

      nix = {
        enable = false;
        settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
      };

      system.stateVersion = 6;
    };
}
