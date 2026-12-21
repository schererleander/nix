{
  lib,
  stdenvNoCC,
  callPackage,
}:
callPackage (if stdenvNoCC.hostPlatform.isDarwin then ./darwin.nix else ./linux.nix) {
  version = "19.39161.4";
  meta = {
    description = "Official Claude desktop application";
    homepage = "https://claude.com/download";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "claude-desktop";
  };
}
