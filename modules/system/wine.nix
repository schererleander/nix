{
  flake.modules.homeManager.wine =
    { pkgs, ... }:
    let
      wine = pkgs.wineWow64Packages.stagingFull;

      winetricksFixed = pkgs.writeShellScriptBin "winetricks" ''
        export WINE="${wine}/bin/wine"
        export WINESERVER="${wine}/bin/wineserver"
        export WINE_BIN="${wine}/bin/.wine"
        export WINESERVER_BIN="${wine}/bin/wineserver"

        exec ${pkgs.winetricks}/bin/winetricks "$@"
      '';
    in
    {
      home.packages = [
        wine
        winetricksFixed

        pkgs.unzip
        pkgs.cabextract
      ];
    };
}
