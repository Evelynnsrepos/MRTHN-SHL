# GRUB theme + Plymouth theme for the MRTHN boot sequence, drawn by boot/gen.py in the given colors.
{ lib, runCommand, python3, grub2, departure-mono, jetbrains-mono,
  # one attrset, not separate args: callPackage would fill a bare `ink` with pkgs.ink
  colors ? { } }:
let
  py = python3.withPackages (ps: [ ps.pillow ]);
  jbm = "${jetbrains-mono}/share/fonts/truetype";
  c = { main = "#7FD400"; accent = "#F2F2EE"; bg = "#050507"; ink = "#F2F2EE"; } // colors;
  micro = "${departure-mono}/share/fonts/otf/DepartureMono-Regular.otf";
in
runCommand "mrthn-boot" { nativeBuildInputs = [ py grub2 ]; } ''
  cp ${../boot/gen.py} gen.py; cp ${../boot/theme.script} theme.script
  ${py}/bin/python3 gen.py work --micro ${micro} --mono ${jbm}/JetBrainsMono-Bold.ttf \
    --main '${c.main}' --accent '${c.accent}' --bg '${c.bg}' --ink '${c.ink}'

  # GRUB: NixOS loads every .pf2 in the theme folder, so the fonts named in theme.txt resolve
  mkdir -p $out/grub
  cp work/grub/* $out/grub/
  grub-mkfont -s 18 -o $out/grub/jbm-regular-18.pf2 ${jbm}/JetBrainsMono-Regular.ttf
  grub-mkfont -s 24 -o $out/grub/jbm-regular-24.pf2 ${jbm}/JetBrainsMono-Regular.ttf
  grub-mkfont -s 24 -o $out/grub/jbm-bold-24.pf2 ${jbm}/JetBrainsMono-Bold.ttf
  grub-mkfont -s 48 -o $out/grub/jbm-bold-48.pf2 ${jbm}/JetBrainsMono-Bold.ttf
  grub-mkfont -s 16 -o $out/grub/departure-16.pf2 ${micro}

  t=$out/share/plymouth/themes/mrthn
  mkdir -p $t
  cp work/plymouth/* $t/
  substituteInPlace $t/mrthn.plymouth --replace-fail @THEMEDIR@ $t
''
