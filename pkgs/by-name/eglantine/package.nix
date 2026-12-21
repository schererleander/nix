{
  lib,
  eden,
  fetchFromGitHub,
  applyPatches,
  sdl3,
}:
let
  version = "24";

  src = fetchFromGitHub {
    owner = "notsapinho";
    repo = "Eglantine";
    tag = "build-${version}";
    hash = "sha256-2K+uy5HxTtDr7MofX2p1VzwX9CyghV5FvgdEthORjFE=";
  };

  bundled = {
    reshade = applyPatches {
      name = "reshade-source";
      src = fetchFromGitHub {
        owner = "crosire";
        repo = "reshade";
        tag = "v6.8.0";
        hash = "sha256-K6QC7CLqy8M318n9WbuqGvcRF9g9abvDD/xbr7T+nXo=";
      };
      patches = [ "${src}/.patch/reshade/0001-from-chars-fallback.patch" ];
    };

    zstd = fetchFromGitHub {
      owner = "facebook";
      repo = "zstd";
      rev = "33618c89e511637f8a6ef955b3501766d71feb53";
      hash = "sha256-UP99PUq8N+fmU972Jxim4f9u//T+4hRW+wuTZzWg3uI=";
    };

    zbic = fetchFromGitHub {
      owner = "kinnay";
      repo = "zbic";
      rev = "11b08f2712264bbed731545085cbd9702096ceb7";
      hash = "sha256-pHvxa1gkUvQo6mUgmLWtj1kcu01BLdGmttZyb8ZAj/o=";
    };

    sirit = applyPatches {
      name = "sirit-source";
      src = fetchFromGitHub {
        owner = "eden-emulator";
        repo = "sirit";
        tag = "v1.0.5";
        hash = "sha256-T4f1C33rh8KEXPyxPiIbdDUQLGT3ufTIt4XmgSsLRpA=";
      };
      patches = map (p: "${src}/.patch/sirit/${p}") [
        "0001-include-cstdlib.patch"
        "0001-cooperative-matrix.patch"
        "0002-compile-options.patch"
        "0003-array-length.patch"
      ];
    };
  };
in
eden.overrideAttrs (
  _finalAttrs: prevAttrs: {
    pname = "eglantine";
    inherit version src;

    patches = [ ];

    buildInputs = prevAttrs.buildInputs ++ [ sdl3 ];

    postConfigure = "";

    cmakeFlags =
      prevAttrs.cmakeFlags
      ++ lib.concatLists (
        lib.mapAttrsToList (name: dir: [
          (lib.cmakeBool "${name}_FORCE_BUNDLED" true)
          (lib.cmakeFeature "${name}_CUSTOM_DIR" "${dir}")
        ]) bundled
      )
      ++ [
        (lib.cmakeBool "ENABLE_WERROR" false)
        # needs NVIDIA's Streamline SDK
        (lib.cmakeBool "ENABLE_NVIDIA_DLSS" false)
        (lib.cmakeFeature "TITLE_BAR_FORMAT_IDLE" "Eglantine | build-${version} (nix) {}")
        (lib.cmakeFeature "TITLE_BAR_FORMAT_RUNNING" "Eglantine | build-${version} (nix) | {}")
      ];

    postInstall = ''
      mv $out/bin/eden-cli $out/bin/eglantine-cli
      if [ -e $out/bin/eden-room ]; then mv $out/bin/eden-room $out/bin/eglantine-room; fi

      for f in applications/dev.eden_emu.eden.desktop mime/packages/dev.eden_emu.eden.xml metainfo/dev.eden_emu.eden.metainfo.xml; do
        mv "$out/share/$f" "$out/share/''${f/dev.eden_emu.eden/dev.eglantine.eglantine}"
      done
      rm $out/share/icons/hicolor/scalable/apps/dev.eden_emu.eden.svg
      install -Dm444 $src/dist/Eglantine.png $out/share/pixmaps/dev.eglantine.eglantine.png

      install -Dm444 $src/dist/72-eden-input.rules $out/lib/udev/rules.d/72-eglantine-input.rules
    '';

    passthru =
      removeAttrs prevAttrs.passthru [
        "updateScript"
        "compat-list"
      ]
      // {
        inherit bundled;
      };

    meta = prevAttrs.meta // {
      description = "Experimental Switch 2 emulator based on Eden";
      homepage = "https://github.com/notsapinho/Eglantine";
      mainProgram = "eglantine";
      maintainers = [ ];
      platforms = [ "x86_64-linux" ];
    };
  }
)
