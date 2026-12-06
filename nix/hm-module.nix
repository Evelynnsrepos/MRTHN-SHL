self:
{ config, lib, pkgs, ... }:
let
  cfg = config.programs.mrthn-shl;
  json = pkgs.formats.json { };
in
{
  options.programs.mrthn-shl = {
    enable = lib.mkEnableOption "MRTHN-SHL (not install-ready yet)";
    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
      description = "The MRTHN-SHL package.";
    };
    settings = lib.mkOption {
      type = json.type;
      default = { };
      example = { channel = "LIME"; intensity = "full"; };
      description = "Written to ~/.config/mrthn-shl/config.json. Invalid values fall back to defaults.";
    };
    systemd.enable = lib.mkEnableOption "starting MRTHN-SHL with the graphical session (restarts on crash)";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ cfg.package ];

    xdg.configFile."mrthn-shl/config.json" = lib.mkIf (cfg.settings != { }) {
      source = json.generate "mrthn-shl-config.json" ({ version = 1; } // cfg.settings);
    };

    systemd.user.services.mrthn-shl = lib.mkIf cfg.systemd.enable {
      Unit = {
        Description = "MRTHN-SHL desktop shell";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
        StartLimitIntervalSec = 60;
        StartLimitBurst = 5;
      };
      Service = {
        ExecStart = lib.getExe cfg.package;
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };
  };
}
