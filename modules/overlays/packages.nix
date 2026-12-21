let
  byName = ../../pkgs/by-name;
  pythonModules = ../../pkgs/python-modules;
in
{
  flake.overlays.packages =
    final: prev:
    prev.lib.packagesFromDirectoryRecursive {
      inherit (final) callPackage;
      directory = byName;
    }
    // {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (
          pythonFinal: _:
          prev.lib.packagesFromDirectoryRecursive {
            inherit (pythonFinal) callPackage;
            directory = pythonModules;
          }
        )
      ];
    };

  perSystem =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    let
      names = directory: builtins.attrNames (builtins.readDir directory);
    in
    {
      packages = lib.filterAttrs (_: lib.meta.availableOn pkgs.stdenv.hostPlatform) (
        lib.getAttrs (names byName) pkgs
        // lib.getAttrs (
          names pythonModules
          ++ [
            "idapro"
            "ida-domain"
          ]
        ) pkgs.python3Packages
      );

      checks = removeAttrs config.packages [
        "claude-desktop"
        "eglantine"
        "hytale-launcher"
        "ida-pro"
        "ida-mcp"
      ];
    };
}
