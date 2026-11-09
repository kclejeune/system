{ config, ... }:
let
  flakeCfg = config;
in
{
  flake.nixosModules.hyprland =
    {
      config,
      lib,
      pkgs,
      inputs,
      ...
    }:
    let
      theme = flakeCfg.flake.lib.mkTheme pkgs;
    in
    {
      # Apply the complete upstream dependency set only to desktop hosts.
      # Home Manager shares this pkgs instance, keeping compositor and portal aligned.
      nixpkgs.overlays = [
        inputs.hyprland.overlays.hyprland-packages
        inputs.hyprland.overlays.hyprland-extras
      ];

      programs.hyprland = {
        enable = true;
        xwayland.enable = true;
        withUWSM = true;
      };
      programs.uwsm.enable = true;

      services.displayManager.noctalia-greeter = {
        enable = true;
        passwordless-sync-users = [ config.user.name ];
        settings = {
          session.default = "hyprland-uwsm.desktop";
          user.default = config.user.name;
          # Appearance stays mutable through Noctalia's constrained sync helper.
          cursor = {
            theme = theme.gtk.cursorName;
            size = 24;
            path = "${pkgs.catppuccin-cursors.mochaDark}/share/icons";
          };
          output.scales = lib.concatStringsSep "; " (
            lib.mapAttrsToList (
              output: scale: "${output}:${toString scale}"
            ) config.services.greeter.outputScales
          );
          auth.allow_empty_password = config.services.greeter.fingerprint;
        };
      };

      # Seed the first login before the user's shell has synced its appearance.
      # C leaves subsequent shell-driven syncs intact.
      systemd.tmpfiles.rules =
        let
          initialAppearance = (pkgs.formats.toml { }).generate "noctalia-greeter-sync.toml" {
            appearance = {
              scheme = "Catppuccin";
              theme_mode = "dark";
              font_family = theme.gtk.fontName;
              wallpaper = {
                path = "${./assets/regreet-background.png}";
                fill_mode = "crop";
              };
            };
          };
        in
        [ "C /var/lib/noctalia-greeter/sync.toml 0644 greeter greeter - ${initialAppearance}" ];

      # The greeter ships its own compositor; no cage or GTK wrapper is needed.
      services.greetd.enable = true;
      users.users.greeter.home = "/var/lib/noctalia-greeter";
      systemd.services.greetd.serviceConfig = {
        StandardError = "journal";
        StandardOutput = "journal";
      };
      systemd.services."user@".serviceConfig = {
        StandardError = "journal";
        StandardOutput = "journal";
        Environment = [
          "SYSTEMD_LOG_LEVEL=err"
          "SYSTEMD_LOG_TARGET=journal"
        ];
      };
      environment.variables = {
        LIBSEAT_BACKEND = "logind";
        UWSM_SILENT_START = "1";
      };
      systemd.user.settings.Manager = {
        LogLevel = "err";
        LogTarget = "journal";
        ShowStatus = "no";
      };
      fonts.packages = [ pkgs.open-sans ];

      # greetd substacks `login` (fingerprint then password), and fprintAuth
      # is inert there. A fingerprint login can't unlock the keyring, so
      # `greeter.fingerprint = false` points greetd's auth at a
      # fingerprint-free copy; tpm-keyring-unlock solves it with the TPM instead.
      assertions = [
        {
          assertion = config.services.greeter.fingerprint || !config.services.tpm-keyring-unlock.enable;
          message = "services.greeter.fingerprint = false conflicts with services.tpm-keyring-unlock, which owns greetd's auth stack.";
        }
      ];
      security.pam.services.greetd-password = lib.mkIf (!config.services.greeter.fingerprint) {
        fprintAuth = false;
        enableGnomeKeyring = true;
      };
      security.pam.services.greetd.rules.auth = lib.mkIf (!config.services.greeter.fingerprint) (
        lib.mkForce {
          password = {
            order = 100;
            control = "substack";
            modulePath = "greetd-password";
          };
        }
      );

      programs.gnupg.agent.pinentryPackage = pkgs.pinentry-gnome3;

      xdg.portal = {
        enable = true;
        # Launch URL handlers outside the caller's terminal and wrapper environment.
        xdgOpenUsePortal = true;
        extraPortals = [
          pkgs.xdg-desktop-portal-hyprland
          pkgs.xdg-desktop-portal-gtk
        ];
      };

      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };

      security.polkit.enable = true;

      hardware.bluetooth.enable = true;

      services.gnome.gnome-keyring.enable = true;

      # Imported here because it needs greetd, fprintd and gnome-keyring, which
      # this module owns; tpm-unlock enables it once Secure Boot is on.
      imports = [
        inputs.noctalia-greeter.nixosModules.default
        flakeCfg.flake.nixosModules.tpm-keyring-unlock
        {
          options.services.greeter.outputScales = lib.mkOption {
            type = lib.types.attrsOf (lib.types.either lib.types.int lib.types.float);
            default = { };
            example = {
              eDP-1 = 2;
            };
            description = "Per-output scale applied to the Noctalia greeter compositor.";
          };
          options.services.greeter.fingerprint = lib.mkOption {
            type = lib.types.bool;
            default = true;
            description = ''
              Whether the greeter accepts fingerprint login. Fingerprint
              logins can't unlock the GNOME login keyring (no password to
              hand it), so disable this for password-only greeter auth.
              Other PAM services (sudo, the lock screen) are unaffected.
            '';
          };
        }
      ];

      # fprintd keeps a stale USB handle across suspend ("Device was already
      # claimed" on resume); it's dbus-activated, so it restarts on demand.
      systemd.services.fprintd.unitConfig = {
        Conflicts = [ "sleep.target" ];
        Before = [ "sleep.target" ];
      };

      services.upower.enable = true;
      services.power-profiles-daemon.enable = lib.mkDefault true;

      hm.imports = [ flakeCfg.flake.homeModules.hyprland ];
    };
}
