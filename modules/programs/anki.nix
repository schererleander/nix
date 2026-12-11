{
  flake.modules.homeManager.anki =
    { osConfig, ... }:
    {
      programs.anki = {
        enable = true;
        style = "native";
        theme = "followSystem";
        profiles."User 1" = {
          sync = {
            autoSync = true;
            syncMedia = true;
            usernameFile = osConfig.sops.secrets.anki_username.path;
            keyFile = osConfig.sops.secrets.anki_syncKey.path;
          };
        };
        # TODO: Re-enable review-heatmap once the PyQt5 build's SIP ABI mismatch is fixed.
      };
    };
}
