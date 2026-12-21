{
  stdenvNoCC,
  buildFHSEnv,
  dpkg,
  fetchurl,
  lib,
  writeShellScriptBin,
  OVMF,
  version,
  meta,
}:
let
  inherit (stdenvNoCC) hostPlatform;

  sources = {
    x86_64-linux = {
      arch = "amd64";
      hash = "sha256-3dYcEzza+8ewJabvAw7+ccL8mft4urOU80bbqKSmhqU=";
    };
    aarch64-linux = {
      arch = "arm64";
      hash = "sha256-+o6JkTPZ5SVx9f656JgvqSFRtgCUfVx+TuSbsLHUnPU=";
    };
  };

  unwrapped = stdenvNoCC.mkDerivation (finalAttrs: {
    pname = "claude-desktop-unwrapped";
    inherit version;

    src =
      let
        source = sources.${hostPlatform.system};
      in
      fetchurl {
        url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${finalAttrs.version}_${source.arch}.deb";
        inherit (source) hash;
      };

    # dpkg's setup hook unpacks the .deb.
    strictDeps = true;
    nativeBuildInputs = [ dpkg ];

    # keep bundled electron and vm images as is
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib" "$out/share"
      cp -a usr/lib/claude-desktop "$out/lib/"
      cp -a usr/share/applications usr/share/icons "$out/share/"
      install -Dm644 -t "$out/share/mime/packages" usr/lib/claude-desktop/resources/linux-mime/com.anthropic.Claude.xml
      runHook postInstall
    '';

    meta = meta // {
      platforms = builtins.attrNames sources;
    };
  });

  firmware = if hostPlatform.isAarch64 then "AAVMF" else "OVMF";

  hostXdgOpen = writeShellScriptBin "xdg-open" ''
    exec systemd-run --user --quiet --collect -- /run/current-system/sw/bin/xdg-open "$@"
  '';
in
buildFHSEnv {
  pname = "claude-desktop";
  inherit (unwrapped) version meta;

  multiArch = false;
  targetPkgs = p: [
    p.alsa-lib
    p.at-spi2-atk
    p.at-spi2-core
    p.atk
    p.bash
    p.bubblewrap
    p.cacert
    p.cairo
    p.coreutils
    p.cups
    p.curl
    p.dbus
    p.expat
    p.fontconfig
    p.freetype
    p.gdk-pixbuf
    p.git
    p.glib
    p.gsettings-desktop-schemas
    p.gtk3
    p.libayatana-appindicator
    p.libcap_ng
    p.libdrm
    p.libgbm
    p.libGL
    p.libnotify
    p.libseccomp
    p.libsecret
    p.libuuid
    p.libx11
    p.libxcb
    p.libxcomposite
    p.libxdamage
    p.libxext
    p.libxfixes
    p.libxkbcommon
    p.libxrandr
    p.libxtst
    p.mesa
    p.nspr
    p.nss
    p.openssh
    p.pango
    p.pipewire
    p.qemu
    p.socat
    p.stdenv.cc.cc.lib
    p.systemd
    p.virtiofsd
    p.wayland
    p.xdg-utils
    (lib.hiPrio hostXdgOpen)
    p.zlib
  ];

  extraBuildCommands = ''
    mkdir -p "$out/usr/share/${firmware}"
    ln -s ${OVMF.fd}/FV/${firmware}_CODE.fd "$out/usr/share/${firmware}/${firmware}_CODE.fd"
    ln -s ${OVMF.fd}/FV/${firmware}_VARS.fd "$out/usr/share/${firmware}/${firmware}_VARS.fd"
  '';

  runScript = "${unwrapped}/lib/claude-desktop/claude-desktop";

  extraInstallCommands = ''
    ln -s ${unwrapped}/share "$out/share"
  '';

  passthru = { inherit unwrapped; };
}
