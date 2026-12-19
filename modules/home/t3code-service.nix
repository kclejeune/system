_: {
  flake.homeModules.t3code-service =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) isDarwin isLinux;
      cfg = config.services.t3code-worker;
      separateDesktopState = config.desktop.enable && !cfg.useDefaultDataDir;
      command = [
        (lib.getExe pkgs.llm-agents.t3code)
        "serve"
        "--host"
        "127.0.0.1"
        "--port"
        (if separateDesktopState then "43773" else "3773")
      ]
      ++ lib.optionals separateDesktopState [
        "--base-dir"
        "${config.home.homeDirectory}/.t3-worker"
      ];
      path = lib.concatStringsSep ":" (
        [
          "${config.home.profileDirectory}/bin"
          "/run/current-system/sw/bin"
        ]
        ++ lib.optionals isDarwin [
          "/opt/homebrew/bin"
          "/usr/bin"
          "/bin"
          "/usr/sbin"
          "/sbin"
        ]
      );
    in
    {
      options.services.t3code-worker = {
        enable = lib.mkEnableOption "the headless T3 Code server";
        useDefaultDataDir = lib.mkEnableOption ''
          the worker owning the default T3 Code data directory on a desktop host.
          Turn off Local environment in the desktop app and pair it with the worker
        '';
      };

      config = lib.mkMerge [
        (lib.mkIf (config.desktop.enable && (!cfg.enable || separateDesktopState)) {
          home.activation.t3DesktopLocal =
            lib.hm.dag.entryAfter [ (if isDarwin then "setupLaunchAgents" else "reloadSystemd") ]
              /* bash */ ''
                (
                  [[ ! -v DRY_RUN ]] || exit 0
                  desktop="$HOME/.t3"
                  worker="$HOME/.t3-worker"
                  # Only adopt legacy data once. A later side-by-side worker
                  # owns its history even after the service is disabled.
                  migrated="$HOME/.local/state/t3-desktop-migrated"
                  if ${lib.boolToString (!cfg.enable)} && [[ ! -e "$migrated" && ! -L "$worker" && -f "$worker/userdata/statev2.sqlite" ]]; then
                    # A server with open files could recreate its old home after the move.
                    for base in "$worker" "$desktop"; do
                      runtime="$base/userdata/server-runtime.json"
                      [[ -f "$runtime" ]] || continue
                      pid=$(${lib.getExe pkgs.jq} -r '.pid // empty' "$runtime")
                      if [[ "$pid" =~ ^[1-9][0-9]*$ ]] && kill -0 "$pid" 2>/dev/null; then
                        echo "T3 server $pid is still running. Stop it and retry activation." >&2
                        exit 1
                      fi
                    done

                    # Rename the whole home, including SQLite sidecars, without copying.
                    move=(${pkgs.coreutils}/bin/mv -T --no-copy --update=none-fail)
                    archive=""
                    target=""
                    if [[ -L "$desktop" && "$desktop" -ef "$worker" ]]; then
                      target=$(readlink "$desktop")
                      unlink "$desktop"
                    elif [[ -e "$desktop" || -L "$desktop" ]]; then
                      archive=$(mktemp -d "$HOME/.t3-desktop-backup.XXXXXXXX")
                      "''${move[@]}" "$desktop" "$archive/home"
                    fi
                    if ! "''${move[@]}" "$worker" "$desktop"; then
                      if [[ -n "$archive" ]]; then
                        "''${move[@]}" "$archive/home" "$desktop"
                      elif [[ -n "$target" ]]; then
                        ln -sT "$target" "$desktop"
                      fi
                      exit 1
                    fi
                  fi

                  # Local is the default when the key is absent.
                  settings="$HOME/.t3/userdata/desktop-settings.json"
                  if [[ -f "$settings" ]] &&
                    ${lib.getExe pkgs.jq} -e '.localEnvironmentEnabled == false' "$settings" >/dev/null; then
                    tmp=$(mktemp "$settings.XXXXXX")
                    trap 'rm -f "$tmp"' EXIT
                    ${lib.getExe pkgs.jq} 'del(.localEnvironmentEnabled)' "$settings" > "$tmp"
                    mv "$tmp" "$settings"
                  fi
                  if [[ ! -e "$migrated" ]]; then
                    mkdir -p "$(dirname "$migrated")"
                    touch "$migrated"
                  fi
                )
              '';
        })
        (lib.mkIf (isLinux && cfg.enable) {
          systemd.user.services.t3code-worker = {
            Unit.Description = "T3 Code headless server";
            Service = {
              ExecStart = lib.escapeShellArgs command;
              Environment = "PATH=${path}";
              Restart = "on-failure";
              RestartSec = 10;
            };
            Install.WantedBy = [ "default.target" ];
          };
        })
        (lib.mkIf (isDarwin && cfg.enable) {
          launchd.agents.t3code-worker = {
            enable = true;
            domain = "gui";
            config = {
              ProgramArguments = command;
              WorkingDirectory = config.home.homeDirectory;
              EnvironmentVariables.PATH = path;
              KeepAlive = true;
              ThrottleInterval = 10;
            };
          };
        })
      ];
    };
}
