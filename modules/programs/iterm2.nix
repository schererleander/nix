{
  flake.modules.homeManager.iterm2 =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.iterm2 ];
    };
}
