_: {
  # AirPlay receiver (uxplay). Needs the `avahi` module; asserted below.
  flake.nixosModules.airplay =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.services.airplay;
    in
    {
      options.services.airplay = {
        enable = lib.mkEnableOption "the uxplay-backed AirPlay mirroring receiver";

        package = lib.mkPackageOption pkgs "uxplay" { };

        name = lib.mkOption {
          type = lib.types.str;
          default = "airplay";
          description = ''
            AirPlay server name advertised to clients (passed via `-n`).
            uxplay appends `@hostname` automatically; pass `-nh` via
            `extraArgs` to suppress the suffix.
          '';
        };

        openFirewall = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Open the legacy AirPlay port set: TCP 7000/7001/7100 and
            UDP 6000/6001/7011. uxplay is launched with `-p` so it pins
            to this fixed range instead of picking ephemeral ports,
            which would otherwise make the firewall config unworkable.
          '';
        };

        requirePin = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Require the client to enter UxPlay's random four-digit PIN. The PIN
            is displayed by UxPlay when a client attempts to connect.
          '';
        };

        extraArgs = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [
            "-fs"
            "-async"
          ];
          description = "Additional command-line arguments for uxplay(1).";
        };
      };

      config = lib.mkIf cfg.enable {
        assertions = [
          {
            assertion = config.services.avahi.enable;
            message = ''
              services.airplay.enable requires services.avahi.enable = true
              for AirPlay DNS-SD discovery. Enroll the `avahi` nixosModule
              on this host (or set `services.avahi.enable = true` directly).
            '';
          }
        ];

        environment.systemPackages = [ cfg.package ];

        networking.firewall = lib.mkIf cfg.openFirewall {
          allowedTCPPorts = [
            7000
            7001
            7100
          ];
          allowedUDPPorts = [
            6000
            6001
            7011
          ];
        };

        # User service: scope to graphical-session.target so it never starts
        # under greetd's user@997.service (where it squatted port 7000 and
        # flooded journald on cage exit/crash).
        systemd.user.services.airplay = {
          description = "uxplay AirPlay receiver";
          wantedBy = [ "graphical-session.target" ];
          partOf = [ "graphical-session.target" ];
          after = [ "graphical-session.target" ];
          serviceConfig = {
            Type = "simple";
            ExecStart = lib.escapeShellArgs (
              [
                (lib.getExe cfg.package)
                "-n"
                cfg.name
                "-p"
              ]
              ++ lib.optional cfg.requirePin "-pin"
              ++ cfg.extraArgs
            );
            Restart = "on-failure";
            RestartSec = 5;
          };
        };
      };
    };
}
