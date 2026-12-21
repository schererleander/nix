{
  lib,
  stdenv,
  rustPlatform,
  fetchgit,
  linkFarm,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  glslang,
  shaderc,
  llvmPackages_23,
  pkg-config,
  ffmpeg,
  SDL2,
  sdl3,
  vulkan-headers,
  spirv-headers,
  vulkan-memory-allocator,
  vulkan-loader,
  libdecor,
  libxkbcommon,
  wayland,
  libx11,
  libxcursor,
  libxi,
  libxrandr,
  fontconfig,
  curl,
  fsr4-vk,
  withFsr4 ? true,
}:
let
  rustTarget = stdenv.hostPlatform.rust.rustcTarget;

  # nix wrappers give game nix ld.so + rpath
  llvm = linkFarm "longshot-llvm" [
    {
      name = "bin/clang";
      path = lib.getExe' llvmPackages_23.clang "clang";
    }
    {
      name = "bin/clang++";
      path = lib.getExe' llvmPackages_23.clang "clang++";
    }
    {
      name = "bin/ld.lld";
      path = lib.getExe' llvmPackages_23.bintools "ld.lld";
    }
    {
      name = "bin/llvm-ar";
      path = lib.getExe' llvmPackages_23.llvm "llvm-ar";
    }
    {
      name = "bin/llvm-nm";
      path = lib.getExe' llvmPackages_23.llvm "llvm-nm";
    }
  ];

  runtimeLibraries = [
    vulkan-loader
    sdl3
    libdecor
    libxkbcommon
    wayland
    libx11
    libxcursor
    libxi
    libxrandr
    fontconfig
    curl
  ];

  environment = {
    LONGSHOT_LLVM = "${llvm}";
    LONGSHOT_SDL2 = "${lib.getLib SDL2}/lib/libSDL2-2.0.so.0";
    LONGSHOT_VULKAN_HEADERS = "${vulkan-headers}";
    LONGSHOT_SPIRV_HEADERS = "${spirv-headers}";
    LONGSHOT_VMA_HEADERS = "${vulkan-memory-allocator}";
    PKG_CONFIG_PATH = "${lib.getDev ffmpeg}/lib/pkgconfig";
  };

  wrapperArgs = [
    "--prefix"
    "PATH"
    ":"
    (lib.makeBinPath [
      llvmPackages_23.bintools
      llvmPackages_23.llvm
      pkg-config
    ])
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    "${lib.makeLibraryPath runtimeLibraries}:/run/opengl-driver/lib"
  ]
  ++ lib.concatLists (
    lib.mapAttrsToList (name: value: [
      "--set"
      name
      value
    ]) environment
  )
  ++ lib.optionals withFsr4 [
    "--set-default"
    "RX_VK_FSR_DIR"
    "${fsr4-vk}/lib"
  ];
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "longshot";
  version = "4.1.0";

  src = fetchgit {
    url = "https://git.magicbean.dev/MagicBeanDev/Longshot.git";
    tag = "v${finalAttrs.version}";
    hash = "sha256-USoRjOmGYHAAt1Li3VBx1miBv4V4u+Q4TJdr6F+cGqc=";
  };

  cargoHash = "sha256-wcBt9i002YMXEeAp10aLLwwyeHQXb54zE/ZGo+WGUTM=";

  postPatch = ''
    substituteInPlace builder/crates/build-driver/src/sources.rs \
      --replace-fail '(tree == Some(root) && library.is_file())' 'library.is_file()'

    # game links liblongshot_rs.a, which needs the shared libshaderc it was built against
    substituteInPlace builder/crates/build-compile/src/lib.rs \
      --replace-fail 'fn linux_cxx_runtime() -> [String; 3] {' 'fn linux_cxx_runtime() -> [String; 6] {' \
      --replace-fail '["-Wl,--push-state,-Bstatic", "-lstdc++", "-Wl,--pop-state"].map(String::from)' \
        '["-L${lib.getLib shaderc}/lib", "-Wl,-rpath,${lib.getLib shaderc}/lib", "-lshaderc_shared", "-Wl,--push-state,-Bstatic", "-lstdc++", "-Wl,--pop-state"].map(String::from)'
  '';

  nativeBuildInputs = [
    glslang
    copyDesktopItems
    makeWrapper
  ];

  buildInputs = [ shaderc ];

  # combined static lib from nixpkgs nests libSPIRV-Tools-opt.a, misses glslang
  env.SHADERC_LIB_DIR = "${lib.getLib shaderc}/lib";

  buildType = "dist";
  cargoBuildFlags = [
    "-p"
    "longshot-builder"
  ];

  preBuild = ''
    cargo run --offline --locked -p gen-shaders -- all --pinned
  '';

  postBuild = ''
    LONGSHOT_REQUIRE_SHADERS=1 cargo build --offline --locked --profile game \
      -p longshot-rs --target ${rustTarget} -j "$NIX_BUILD_CORES"
  '';

  # workspace tests need dump and toolchain
  doCheck = false;

  desktopItems = [
    (makeDesktopItem {
      name = "longshot";
      desktopName = "Longshot";
      comment = "Play Longshot";
      exec = "longshot";
      icon = "longshot";
      startupWMClass = "dev.magicbean.Longshot";
      categories = [ "Game" ];
    })
  ];

  postInstall = ''
    tree="$out/share/longshot/tree"
    mkdir -p "$tree/longshot-rs/prebuilt/linux-x64"
    cp -r Cargo.toml Cargo.lock LICENSE tools.lock host game gpu third_party gen "$tree/"
    cp -r longshot-rs/. "$tree/longshot-rs/"
    mkdir -p "$tree/assets" "$tree/builder/crates/ui"
    cp -r assets/profiles assets/pipeline_states assets/prompt_faces assets/addresses.ini \
      assets/longshot*.png assets/longshot*.ico assets/branding "$tree/assets/"
    cp -r builder/crates/ui/fonts "$tree/builder/crates/ui/"
    rm -rf "$tree/third_party/a64-kit" "$tree/third_party/tracy" "$tree/third_party/fidelityfx-sdk"
    install -Dm644 target/${rustTarget}/game/liblongshot_rs.a "$tree/longshot-rs/prebuilt/linux-x64/liblongshot_rs.a"
    printf 'v%s\n' ${finalAttrs.version} > "$tree/VERSION"
    echo source > "$tree/BUILD_ORIGIN"

    install -Dm644 assets/longshot.png "$out/share/pixmaps/longshot.png"

    mv "$out/bin/longshot-builder" "$out/share/longshot/longshot-builder"
    # keep saves and builds out of store, across versions
    makeWrapper "$out/share/longshot/longshot-builder" "$out/bin/longshot" \
      --run 'data="''${XDG_DATA_HOME:-$HOME/.local/share}/longshot"' \
      --run 'export LONGSHOT_PROFILE_DIR="''${LONGSHOT_PROFILE_DIR:-$data/profile}"' \
      --run 'export LONGSHOT_BUILDS_DIR="''${LONGSHOT_BUILDS_DIR:-$data/builds}"' \
      --set LONGSHOT_ROOT "$tree" \
      ${lib.escapeShellArgs wrapperArgs}
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$TMPDIR" "$out/bin/longshot" --version
    runHook postInstallCheck
  '';

  meta = {
    description = "Builder and launcher for native Linux game recompilations";
    homepage = "https://git.magicbean.dev/MagicBeanDev/Longshot";
    license = lib.licenses.gpl3Plus;
    mainProgram = "longshot";
    platforms = [ "x86_64-linux" ];
  };
})
