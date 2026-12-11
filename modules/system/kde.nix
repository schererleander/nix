{
  flake.modules.nixos.kde =
    { pkgs, ... }:
    {
      services.displayManager.sddm = {
        enable = true;
        wayland.enable = true;
      };

      services.desktopManager.plasma6.enable = true;

      security.pam.services.sddm.enableKwallet = true;

      environment.plasma6.excludePackages = with pkgs.kdePackages; [
        kate
        discover
        kontact
        ktnef
        kmail
        merkuro
      ];

      environment.variables = {
        XCURSOR_THEME = "breeze_cursors";
        XCURSOR_SIZE = "24";
      };

      environment.systemPackages =
        (with pkgs.kdePackages; [
          (spectacle.override {
            tesseractLanguages = [
              "eng"
              "deu"
            ];
          })
          partitionmanager
          filelight
          isoimagewriter
          kalk
          kcolorchooser
          kolourpaint
          skanpage
        ])
        ++ (with pkgs; [
          unrar
          rar
        ]);
    };
}
