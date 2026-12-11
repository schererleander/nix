{
  flake.modules.homeManager.schererleander-base =
    { inputs, pkgs, ... }:
    {
      imports = with inputs.self.modules.homeManager; [
        gpg
        git
        github
        zsh
        tmux
        neovim
        zed
        lsp
        anki
        spotify
        discord
        latex
        claude-code
      ];

      home = {
        file.".config/nixpkgs/config.nix".text = "{ allowUnfree = true; }";

        username = "schererleander";
        stateVersion = "26.05";
        packages = with pkgs; [
          obsidian
          jetbrains.datagrip
          jetbrains.idea
          jetbrains.webstorm
          claude-desktop
          element-desktop
        ];
      };
    };
}
