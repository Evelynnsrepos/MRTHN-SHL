self:
{ config, lib, pkgs, ... }:
let
  cfg = config.mrthn-shl.boot;
  # same channels as shell/Theme/Theme.qml
  channels = {
    LIME = { main = "#7FD400"; accent = "#F2F2EE"; bg = "#050507"; ink = "#F2F2EE"; };
    RED = { main = "#FF2A1F"; accent = "#F2EA10"; bg = "#050507"; ink = "#F2F2EE"; };
    UPLINK = { main = "#1428FF"; accent = "#3CF05A"; bg = "#06082A"; ink = "#F2F2EE"; };
    NEURO = { main = "#7A2BFF"; accent = "#36E6D4"; bg = "#050507"; ink = "#F2F2EE"; };
  };
  colors = channels.${cfg.channel} // lib.filterAttrs (_: v: v != null) cfg.colors;
  color = lib.mkOption { type = lib.types.nullOr (lib.types.strMatching "#[0-9A-Fa-f]{6}"); default = null; };
in
{
  options.mrthn-shl.boot = {
    grub.enable = lib.mkEnableOption "the MRTHN GRUB theme (sets boot.loader.grub.theme and splashImage; your other GRUB settings stay yours)";
    plymouth.enable = lib.mkEnableOption "the MRTHN runner-defrag Plymouth splash, with a quiet kernel console";
    channel = lib.mkOption {
      type = lib.types.enum (lib.attrNames channels);
      default = "LIME";
      description = "Color channel, as in the shell. Dark channels only: boot screens stay black.";
    };
    colors = { main = color; accent = color; bg = color; ink = color; };
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ./boot.nix { inherit colors; };
      defaultText = lib.literalExpression "MRTHN boot themes in the chosen colors";
      description = "The generated GRUB and Plymouth themes.";
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.grub.enable {
      boot.loader.grub.theme = "${cfg.package}/grub";
      # GRUB keeps showing splashImage after you pick an entry; NixOS' default is its old logo art
      boot.loader.grub.splashImage = lib.mkOverride 900 "${cfg.package}/grub/handoff.png";   # beats NixOS mkDefault, loses to yours
    })
    (lib.mkIf cfg.plymouth.enable {
      boot.plymouth = {
        enable = true;
        themePackages = [ cfg.package ];
        theme = "mrthn";
      };
      # Keep kernel/systemd text off the splash. Errors still reach the journal; Esc shows the log.
      boot.consoleLogLevel = lib.mkDefault 3;
      boot.kernelParams = [ "quiet" "splash" "udev.log_level=3" "systemd.show_status=auto" ];
    })
  ];
}
