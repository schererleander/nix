{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  version,
  meta,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "claude-desktop";
  inherit version;

  src = fetchurl {
    url = "https://downloads.claude.ai/releases/darwin/universal/${finalAttrs.version}/Claude-bdcc341237f0c18e7a65968e2f60a781969860d6.zip";
    hash = "sha256-jMmZONvR8kejvkujS18mSzPYZWoS5BJqDs+9f7RU3uI=";
  };

  strictDeps = true;
  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";

  # keep signed bundle intact
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out/Applications" "$out/bin"
    cp -a Claude.app "$out/Applications/"
    ln -s "$out/Applications/Claude.app/Contents/MacOS/Claude" "$out/bin/claude-desktop"
    runHook postInstall
  '';

  meta = meta // {
    platforms = lib.platforms.darwin;
  };
})
