{
  flake.modules.homeManager.iterm2 =
    { lib, pkgs, ... }:
    let
      # "#rrggbb" -> iTerm colour dict
      color =
        hex:
        let
          channel = i: lib.fromHexString (builtins.substring i 2 hex) / 255.0;
        in
        {
          "Color Space" = "sRGB";
          "Red Component" = channel 1;
          "Green Component" = channel 3;
          "Blue Component" = channel 5;
        };

      # gruvbox, pure black bg
      ansi = [
        "#282828"
        "#cc241d"
        "#98971a"
        "#d79921"
        "#458588"
        "#b16286"
        "#689d6a"
        "#a89984"
        "#928374"
        "#fb4934"
        "#b8bb26"
        "#fabd2f"
        "#83a598"
        "#d3869b"
        "#8ec07c"
        "#ebdbb2"
      ];

      profile = {
        Name = "Gruvbox";
        Guid = "gruvbox-nix";
        "Background Color" = color "#000000";
        "Foreground Color" = color "#fbf1c7";
        "Bold Color" = color "#ffffff";
        "Cursor Color" = color "#ebdbb2";
        "Cursor Text Color" = color "#000000";
        "Selection Color" = color "#504945";
        "Selected Text Color" = color "#ebdbb2";
        "Link Color" = color "#83a598";
      }
      // lib.listToAttrs (
        lib.imap0 (i: hex: lib.nameValuePair "Ansi ${toString i} Color" (color hex)) ansi
      );
    in
    {
      home.packages = [ pkgs.iterm2 ];

      home.file."Library/Application Support/iTerm2/DynamicProfiles/gruvbox.json".text = builtins.toJSON {
        Profiles = [ profile ];
      };
    };
}
