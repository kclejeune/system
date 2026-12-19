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
                  set -e
                  umask 077
                  desktop="$HOME/.t3"
                  worker="$HOME/.t3-worker"
                  # Only adopt legacy data once. A later side-by-side worker
                  # owns its history even after the service is disabled.
                  migrated="$HOME/.local/state/t3-desktop-migrated"
                  migrateWorkerHome() {
                    [[ ! -L "$worker" && -f "$worker/userdata/statev2.sqlite" ]] || return 0

                    # A stale worker database can coexist with a worker that
                    # actually ran out of ~/.t3. Check the previous generation.
                    local separate=false
                    if [[ ( -e "$desktop" || -L "$desktop" ) && ! "$desktop" -ef "$worker" ]]; then
                      separate=true
                      local previous="''${oldGenPath:-}/${
                        if isDarwin then
                          "LaunchAgents/org.nix-community.home.t3code-worker.plist"
                        else
                          "home-files/.config/systemd/user/t3code-worker.service"
                      }"
                      if [[ -z "''${oldGenPath:-}" || ! -f "$previous" ]] ||
                        ! grep -Fq -- "--base-dir" "$previous" || ! grep -Fq -- "$worker" "$previous"; then
                        echo "Keeping ~/.t3 because the previous worker did not confirm ~/.t3-worker." >&2
                        return 0
                      fi
                    fi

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

                    if "$separate"; then
                      # After shutdown SQLite may need to recover a journal or reopen the WAL.
                      # Only a successful empty query can rule out worker history.
                      local hasThreads
                      if ! hasThreads=$(${lib.getExe' pkgs.sqlite "sqlite3"} -init /dev/null "$worker/userdata/statev2.sqlite" \
                        'SELECT EXISTS (SELECT 1 FROM orchestration_v2_projection_threads);'); then
                        echo "Cannot read the worker database. Resolve the SQLite error and retry activation." >&2
                        exit 1
                      fi
                      if [[ "$hasThreads" == 0 ]]; then
                        echo "Keeping ~/.t3 because the worker database is empty." >&2
                        return 0
                      fi
                      [[ "$hasThreads" == 1 ]] || exit 1
                    fi

                    # Rename the whole home, including SQLite sidecars, without copying.
                    move=(${pkgs.coreutils}/bin/mv -T --no-copy --update=none-fail)
                    if [[ -L "$desktop" && "$desktop" -ef "$worker" ]]; then
                      target=$(readlink "$desktop")
                      unlink "$desktop"
                      if ! "''${move[@]}" "$worker" "$desktop"; then
                        ln -sT "$target" "$desktop"
                        exit 1
                      fi
                    elif "$separate"; then
                      (
                        archive=$(mktemp -d "$HOME/.t3-desktop-backup.XXXXXXXX")
                        copied=()
                        createdClerk=false
                        rollback() {
                          for dst in "''${copied[@]}"; do rm -f -- "$dst"; done
                          if "$createdClerk"; then rmdir "$worker/userdata/clerk"; fi
                          if [[ -e "$archive/home" || -L "$archive/home" ]]; then
                            "''${move[@]}" "$archive/home" "$desktop"
                          fi
                          rmdir "$archive"
                        }
                        trap rollback EXIT
                        # Preserve worker settings and never copy credentials through a symlink.
                        for file in clerk/clerk-tokens.json connection-catalog.json desktop-settings.json; do
                          src="$desktop/userdata/$file"
                          dst="$worker/userdata/$file"
                          if [[ -f "$src" && ! -L "$src" && ! -e "$dst" && ! -L "$dst" ]]; then
                            if [[ "$file" == clerk/* ]]; then
                              [[ ! -L "$worker/userdata/clerk" ]] || exit 1
                              if [[ ! -d "$worker/userdata/clerk" ]]; then
                                mkdir -m700 "$worker/userdata/clerk"
                                createdClerk=true
                              fi
                            fi
                            copied+=("$dst")
                            ${pkgs.coreutils}/bin/install -m600 "$src" "$dst"
                          fi
                        done
                        "''${move[@]}" "$desktop" "$archive/home"
                        "''${move[@]}" "$worker" "$desktop"
                        trap - EXIT
                      )
                    else
                      "''${move[@]}" "$worker" "$desktop"
                    fi
                  }
                  if ${lib.boolToString (!cfg.enable)} && [[ ! -e "$migrated" ]]; then
                    migrateWorkerHome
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
