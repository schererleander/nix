{
  flake.modules.homeManager.anki =
    {
      osConfig,
      lib,
      pkgs,
      ...
    }:
    let
      # nixpkgs anki has no .app on darwin, only bin/anki
      withApp =
        anki:
        pkgs.symlinkJoin {
          inherit (anki) name meta;
          paths = [ anki ];
          postBuild = ''
            app="$out/Applications/Anki.app/Contents"
            mkdir -p "$app/MacOS" "$app/Resources"
            cp ${pkgs.anki.src}/qt/installer/app/resources/anki.icns "$app/Resources/anki.icns"
            cat > "$app/MacOS/Anki" <<EOF
            #!/bin/sh
            exec ${anki}/bin/anki "\$@"
            EOF
            chmod +x "$app/MacOS/Anki"
            cat > "$app/Info.plist" <<EOF
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0">
            <dict>
              <key>CFBundleName</key><string>Anki</string>
              <key>CFBundleDisplayName</key><string>Anki</string>
              <key>CFBundleIdentifier</key><string>net.ankiweb.dtop</string>
              <key>CFBundleExecutable</key><string>Anki</string>
              <key>CFBundleIconFile</key><string>anki</string>
              <key>CFBundlePackageType</key><string>APPL</string>
              <key>CFBundleShortVersionString</key><string>${anki.version or pkgs.anki.version}</string>
              <key>NSHighResolutionCapable</key><true/>
            </dict>
            </plist>
            EOF
          '';
        };
    in
    {
      programs.anki = {
        enable = true;
        package = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
          pkgs.anki // { withAddons = addons: withApp (pkgs.anki.withAddons addons); }
        );
        style = "native";
        theme = "followSystem";
        profiles."User 1" = {
          sync = {
            autoSync = true;
            syncMedia = true;
            usernameFile = osConfig.sops.secrets.anki_username.path;
            keyFile = osConfig.sops.secrets.anki_syncKey.path;
          };
        };
        # TODO: Re-enable review-heatmap once the PyQt5 build's SIP ABI mismatch is fixed.
      };
    };
}
