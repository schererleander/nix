{
  flake.modules.homeManager.schererleander-darwin =
    { inputs, pkgs, ... }:
    {
      imports = with inputs.self.modules.homeManager; [
        schererleander-base
        iterm2
      ];

      home.packages = with pkgs; [
        appcleaner
        moonlight-qt
        rectangle
        wireshark
      ];

      home.homeDirectory = "/Users/schererleander";
    };
}
