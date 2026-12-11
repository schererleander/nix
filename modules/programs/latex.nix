{
  flake.modules.homeManager.latex =
    {
      pkgs,
      ...
    }:
    {
      home.packages = with pkgs; [
        (texliveSmall.withPackages (tpkgs: [
          tpkgs.collection-basic
          tpkgs.collection-latex
          tpkgs.collection-latexrecommended
          tpkgs.biblatex
        ]))
        biber
      ];

      programs.pandoc = {
        enable = true;
        defaults = {
          pdf-engine = "pdflatex";
        };
      };
    };
}
