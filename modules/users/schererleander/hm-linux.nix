{
  flake.modules.homeManager.schererleander-linux =
    { inputs, pkgs, ... }:
    {
      imports = with inputs.self.modules.homeManager; [
        schererleander-base
        firefox
        mpv
        vlc
        nextcloud-client
        jellyfin-desktop
        libreoffice
        wine
        mcp
        minecraft
      ];

      home = {
        homeDirectory = "/home/schererleander";
        packages = with pkgs; [
          hytale-launcher
          ida-pro
          longshot
          renderdoc
          jdk25
          steam-rom-manager
          pcsx2
          # rpcs3
          eden
          eglantine
          dusklight
        ];
      };
    };
}
