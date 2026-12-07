{
  lib,
  stdenvNoCC,
  makeWrapper,
  callPackage,
  quickshell,
  glib,
  qt6,
  coreutils,
  procps,
  gawk,
  dbus,
  libnotify,
  wl-clipboard,
  grim,
  version ? "0.0.0-phase0",
}:
let
  fonts = callPackage ./fonts.nix { };
in
stdenvNoCC.mkDerivation {
  pname = "mrthn-shl";
  inherit version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [ ../shell ../scripts ];
  };

  nativeBuildInputs = [ qt6.qtshadertools makeWrapper ];
  dontWrapQtApps = true; # quickshell is already wrapped; we only use qsb at build time

  buildPhase = ''
    runHook preBuild
    for f in shell/shaders/*.frag; do
      qsb --qt6 -o "$f.qsb" "$f"
    done
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/mrthn-shl $out/bin
    cp -r shell/. $out/share/mrthn-shl/
    rm -f $out/share/mrthn-shl/shaders/*.frag
    ln -s ${fonts} $out/share/mrthn-shl/fonts

    install -Dm755 scripts/mrthn-shl $out/bin/mrthn-shl
    install -Dm755 scripts/perf-test.sh $out/libexec/mrthn-shl/perf-test.sh
    install -Dm755 scripts/preview.sh $out/libexec/mrthn-shl/preview.sh
    wrapProgram $out/bin/mrthn-shl \
      --set-default MRTHN_SHELL_DIR $out/share/mrthn-shl \
      --set MRTHN_PERF_TEST $out/libexec/mrthn-shl/perf-test.sh \
      --set MRTHN_PREVIEW $out/libexec/mrthn-shl/preview.sh \
      --set-default MRTHN_CLI $out/bin/mrthn-shl \
      --set MRTHN_DBUS_CONFIG ${dbus}/share/dbus-1/session.conf \
      --prefix PATH : ${lib.makeBinPath [ quickshell coreutils procps gawk dbus libnotify wl-clipboard grim glib ]}
    runHook postInstall
  '';

  passthru = { inherit fonts; };

  meta = {
    description = "Marathon-inspired desktop shell for niri (not install-ready)";
    license = lib.licenses.mit;
    mainProgram = "mrthn-shl";
    platforms = lib.platforms.linux;
  };
}
