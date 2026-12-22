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
  cava,
  python3,
  evolution-data-server,
  libical,
  gobject-introspection,
  libsoup_3,
  json-glib,
  curl,
  wlsunset,
  ddcutil,
  version ? "0.0.0-phase0",
}:
let
  fonts = callPackage ./fonts.nix { };
  # calendar reader: talks to the evolution-data-server already running in your session
  calendarPython = python3.withPackages (ps: [ ps.pygobject3 ]);
  calendarTypelibs = lib.makeSearchPath "lib/girepository-1.0" [
    evolution-data-server libical glib.out gobject-introspection libsoup_3 json-glib
  ];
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
    install -Dm755 scripts/mrthn-calendar $out/libexec/mrthn-shl/mrthn-calendar
    substituteInPlace $out/libexec/mrthn-shl/mrthn-calendar --replace-fail "#!/usr/bin/env python3" "#!${calendarPython}/bin/python3"
    install -Dm755 scripts/mrthn-queue $out/libexec/mrthn-shl/mrthn-queue
    substituteInPlace $out/libexec/mrthn-shl/mrthn-queue --replace-fail "#!/usr/bin/env python3" "#!${python3}/bin/python3"
    wrapProgram $out/libexec/mrthn-shl/mrthn-calendar --set GI_TYPELIB_PATH ${calendarTypelibs}
    wrapProgram $out/bin/mrthn-shl \
      --set-default MRTHN_SHELL_DIR $out/share/mrthn-shl \
      --set MRTHN_PERF_TEST $out/libexec/mrthn-shl/perf-test.sh \
      --set MRTHN_PREVIEW $out/libexec/mrthn-shl/preview.sh \
      --set-default MRTHN_CLI $out/bin/mrthn-shl \
      --set-default MRTHN_CALENDAR $out/libexec/mrthn-shl/mrthn-calendar \
      --set-default MRTHN_QUEUE $out/libexec/mrthn-shl/mrthn-queue \
      --set MRTHN_DBUS_CONFIG ${dbus}/share/dbus-1/session.conf \
      --prefix PATH : ${lib.makeBinPath [ quickshell coreutils procps gawk dbus libnotify wl-clipboard grim glib cava ]} \
      --suffix PATH : ${lib.makeBinPath [ curl wlsunset ddcutil ]}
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
