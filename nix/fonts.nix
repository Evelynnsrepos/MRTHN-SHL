# Fonts bundled with the shell (all SIL OFL). Loaded by Theme.qml with FontLoader,
# so they work without touching the system's fontconfig.
{ lib, runCommand, fetchurl, departure-mono, jetbrains-mono }:
let
  gf = "https://raw.githubusercontent.com/google/fonts/4662aa00aa3cbe69de11428b65ead922c2ab9683/ofl";
  get = name: path: hash: fetchurl { inherit name hash; url = "${gf}/${path}"; };
  files = {
    "Archivo.ttf" = get "Archivo.ttf" "archivo/Archivo%5Bwdth,wght%5D.ttf" "sha256-DglKfTx8TCXPExDEswAU8drpMyIgscLIj0+plvCwUFM=";
    "Archivo-OFL.txt" = get "Archivo-OFL.txt" "archivo/OFL.txt" "sha256-EItOV8nHltPTjQQoyn7jneR62TGHMCcY2bLYhkubcWs=";
    "SpaceGrotesk.ttf" = get "SpaceGrotesk.ttf" "spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf" "sha256-rK1t4fyTQ29cDx9BN3Ue8E8a6jBj5wNlNZcP/PvXn3I=";
    "SpaceGrotesk-OFL.txt" = get "SpaceGrotesk-OFL.txt" "spacegrotesk/OFL.txt" "sha256-VkzlZcNxxeW78oYAZWWnyapVqfVufKWNVuBdZJ3WGnI=";
    "BigShouldersDisplay.ttf" = get "BigShouldersDisplay.ttf" "bigshouldersdisplay/BigShouldersDisplay%5Bwght%5D.ttf" "sha256-YOII3CdqHDX8W2LpT5+5WcQMEXg6nrdUgXXBSx++tyA=";
    "BigShouldersDisplay-OFL.txt" = get "BigShouldersDisplay-OFL.txt" "bigshouldersdisplay/OFL.txt" "sha256-M4+cBQ8Z2u2h1ZckP69586PUN8M4r1jLcEdhfQzgh3E=";
    # heavy kanji for the workspace labels (Japanese and Chinese numerals, 号 区 第 画)
    "ZenKakuGothicNew-Black.ttf" = get "ZenKakuGothicNew-Black.ttf" "zenkakugothicnew/ZenKakuGothicNew-Black.ttf" "sha256-eVgZqXkYSYGEKZTY9OueFM5EPWh71ecx1spn3tj5ImE=";
    "ZenKakuGothicNew-OFL.txt" = get "ZenKakuGothicNew-OFL.txt" "zenkakugothicnew/OFL.txt" "sha256-D6x4ojXJjWQMsGMy61NiwhHYb6A8AR30OMNQBdIq0sc=";
    # the condensed serif of the banner and inspect widgets
    "InstrumentSerif.ttf" = get "InstrumentSerif.ttf" "instrumentserif/InstrumentSerif-Regular.ttf" "sha256-SY79Rh9t38t6ERv5pWVwnSCF1IIB1QHq2WDZPoT/u4g=";
    "InstrumentSerif-OFL.txt" = get "InstrumentSerif-OFL.txt" "instrumentserif/OFL.txt" "sha256-Ep7XYYlZcWlZ8pQf3VtJ4K1ubB14cmdheGoAJT2GVSE=";
  };
in
runCommand "mrthn-shl-fonts" { } ''
  mkdir -p $out
  ${lib.concatStrings (lib.mapAttrsToList (n: f: "cp ${f} $out/${n}\n") files)}
  cp ${departure-mono}/share/fonts/otf/DepartureMono-Regular.otf $out/DepartureMono.otf
  cp "${jetbrains-mono}/share/fonts/truetype/JetBrainsMono[wght].ttf" $out/JetBrainsMono.ttf
''
