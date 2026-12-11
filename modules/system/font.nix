{
  flake.modules.nixos.font =
    { pkgs, ... }:
    {
      environment.sessionVariables = {
        FREETYPE_PROPERTIES = "cff:no-stem-darkening=0 autofitter:no-stem-darkening=0";
      };

      fonts = {
        enableDefaultPackages = true;
        packages = with pkgs; [
          noto-fonts
          noto-fonts-cjk-sans
          liberation_ttf
          inter
          jetbrains-mono
        ];

        fontconfig = {
          hinting = {
            enable = false;
            style = "none";
          };
          useEmbeddedBitmaps = false;
        };
      };
    };
}
