{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  meta,
}:
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "claude-desktop";
  version = "19.9903.1";

  src = fetchurl {
    url = "https://downloads.claude.ai/releases/darwin/universal/${finalAttrs.version}/Claude-f254c3e77c997354f53c20415f7be138de1bcb8e.zip";
    hash = "sha256-FpqmU/No8/eMpwLU139CGjaPYU1bLGyq7s+iZRxm9G4=";
  };

  strictDeps = true;
  nativeBuildInputs = [ unzip ];
  sourceRoot = ".";

  # Preserve the signed bundle and its Electron runtime.
  dontBuild = true;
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
