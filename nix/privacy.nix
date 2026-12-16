self:
{ config, lib, pkgs, ... }:
# Hardened privacy mode ("SIGNAL SEALED"): the root helper, OpenSnitch, the always-allowed system
# programs, a polkit rule and a timer that follows the VPN. Off until you arm it from the shell.
let
  cfg = config.mrthn-shl.privacy;
  helper = pkgs.runCommand "mrthn-privacy" { nativeBuildInputs = [ pkgs.makeWrapper ]; } ''
    install -Dm755 ${../scripts/mrthn-privacy} $out/bin/mrthn-privacy
    install -Dm644 ${../scripts/privacy-accounts.txt} $out/share/mrthn-shl/privacy-accounts.txt
    patchShebangs $out/bin
    wrapProgram $out/bin/mrthn-privacy \
      --set MRTHN_PRIVACY_ACCOUNTS $out/share/mrthn-shl/privacy-accounts.txt \
      --prefix PATH : ${lib.makeBinPath (with pkgs; [ bash coreutils gnugrep gnused gawk iproute2 nftables wireguard-tools conntrack-tools procps util-linux curl glibc.bin systemd ] ++ lib.optional (cfg.provider == "mullvad") config.services.mullvad-vpn.package)}
  '';
  # System programs that keep working while sealed. Matched on their real store path (Nix wrappers too),
  # so a rebuild updates the rules.
  essential = lib.filterAttrs (_: v: v != null) {
    resolved = "${config.systemd.package}/lib/systemd/systemd-resolved";
    timesyncd = "${config.systemd.package}/lib/systemd/systemd-timesyncd";
    networkmanager = if config.networking.networkmanager.enable then "${config.networking.networkmanager.package}/bin/NetworkManager" else null;
    mullvad = if config.services.mullvad-vpn.enable then "${config.services.mullvad-vpn.package}/bin/mullvad-daemon" else null;
    nix-daemon = if cfg.allowNixDaemon then "${config.nix.package}/bin/nix" else null;   # nix-daemon is a link to nix
  };
  pathRegex = p: "^" + lib.escapeRegex (dirOf p) + "/\\.?" + lib.escapeRegex (baseNameOf p) + "(-wrapped)?$";
  allowRule = name: operand: data: type: {
    name = "000-mrthn-system-${name}";
    enabled = true;
    precedence = true;
    action = "allow";
    duration = "always";
    operator = { inherit type operand data; sensitive = false; list = [ ]; };
  };
in
{
  options.mrthn-shl.privacy = {
    enable = lib.mkEnableOption "the hardened privacy mode: VPN-only kill switch plus an app whitelist (OpenSnitch), armed from the shell";
    provider = lib.mkOption {
      type = lib.types.enum [ "mullvad" "networkmanager" ];
      default = if config.services.mullvad-vpn.enable then "mullvad" else "networkmanager";
      defaultText = lib.literalExpression ''"mullvad" when services.mullvad-vpn is on, else "networkmanager"'';
      description = ''
        Your VPN. "mullvad" also turns on Mullvad's own lockdown mode while armed. "networkmanager" covers
        Proton VPN (its WireGuard config imported into NetworkManager) and any WireGuard or OpenVPN profile.
      '';
    };
    allowLan = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Keep the home network (printer, LAN servers, phone apps) reachable while armed. DNS still only goes through the VPN.";
    };
    allowNixDaemon = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Let nix-daemon download while armed, so you can rebuild without disarming.";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ helper ];
    environment.etc."mrthn-privacy.conf".text = ''
      PROVIDER=${cfg.provider}
      LAN=${if cfg.allowLan then "allow" else "block"}
    '';

    services.opensnitch = {
      enable = true;
      # OPEN mode lets everything through as before; arming adds the deny-all rule
      settings.DefaultAction = "allow";
      rules = lib.mapAttrs' (n: p: lib.nameValuePair "000-mrthn-system-${n}" (allowRule n "process.path" (pathRegex p) "regexp")) essential // {
        "000-mrthn-system-loopback" = allowRule "loopback" "dest.ip" "^(127\\.|::1$)" "regexp";
      };
    };

    # state for the shell, readable by everyone; starts OPEN at every boot
    systemd.tmpfiles.rules = [ "d /run/mrthn-privacy 0755 root root -" ];
    systemd.services.mrthn-privacy-boot = {
      description = "MRTHN privacy mode starts OPEN";
      wantedBy = [ "multi-user.target" ];
      after = [ "opensnitchd.service" ];
      serviceConfig = { Type = "oneshot"; RemainAfterExit = true; ExecStart = "${helper}/bin/mrthn-privacy disarm"; };
    };
    # follows the VPN to a new server and flags a dropped tunnel (BREACH) while armed; does nothing when open
    systemd.services.mrthn-privacy-watch = {
      description = "MRTHN privacy mode: follow the VPN tunnel";
      wantedBy = [ "multi-user.target" ];
      after = [ "mrthn-privacy-boot.service" ];
      serviceConfig = {
        ExecStart = pkgs.writeShellScript "mrthn-privacy-watch" "while sleep 5; do ${helper}/bin/mrthn-privacy refresh || true; done";
        Restart = "always";
      };
    };

    # arm/disarm from the shell: a password once, then a few minutes without asking again
    security.polkit.enable = true;
    security.polkit.extraConfig = ''
      polkit.addRule(function (action, subject) {
        var p = action.lookup("program");
        if (action.id == "org.freedesktop.policykit.exec" && subject.local && subject.active && subject.isInGroup("wheel")
            && (p == "/run/current-system/sw/bin/mrthn-privacy" || p == "${helper}/bin/mrthn-privacy"))
          return polkit.Result.AUTH_ADMIN_KEEP;
      });
    '';
  };
}
