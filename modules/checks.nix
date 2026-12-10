{
  perSystem =
    { lib, pkgs, ... }:
    {
      checks.lint =
        pkgs.runCommand "lint"
          {
            src = lib.fileset.toSource {
              root = ../.;
              fileset = lib.fileset.unions [
                (lib.fileset.fileFilter (file: file.hasExt "nix") ../.)
                ../statix.toml
              ];
            };
            nativeBuildInputs = [
              pkgs.deadnix
              pkgs.nixfmt
              pkgs.statix
            ];
          }
          ''
            cd "$src"
            find . -name '*.nix' -exec nixfmt --check {} +
            deadnix --fail .
            statix check .
            touch "$out"
          '';
    };
}
