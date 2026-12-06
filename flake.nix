{
  description = "MRTHN-SHL: a Marathon-inspired desktop shell for niri (not install-ready)";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAll (pkgs: rec {
        mrthn-shl = pkgs.callPackage ./nix/package.nix { };
        default = mrthn-shl;
      });

      homeManagerModules.default = import ./nix/hm-module.nix self;

      devShells = forAll (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [ quickshell qt6.qtshadertools qt6.qtdeclarative nodejs niri ];
          # `scripts/dev.sh` compiles shaders and links fonts, then runs ./shell with hot reload
          MRTHN_FONTS = self.packages.${pkgs.stdenv.hostPlatform.system}.default.fonts;
        };
      });

      checks = forAll (pkgs: {
        package = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        logic = pkgs.runCommand "mrthn-shl-checks" { nativeBuildInputs = [ pkgs.nodejs pkgs.niri ]; } ''
          cp -r ${./shell} shell; cp -r ${./tests} tests; cp -r ${./scripts} scripts
          node tests/run.mjs
          sh scripts/check-text.sh shell
          # the preview's generated niri config must stay valid for the niri we ship against
          MRTHN_SHELL_DIR=$PWD/shell bash scripts/preview.sh --print-config > preview.kdl
          niri validate -c preview.kdl
          touch $out
        '';
      });
    };
}
