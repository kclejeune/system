{
  description = "nix system configurations";

  nixConfig = {
    extra-substituters = [
      "https://cache.kclj.io"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "cache.kclj.io-1:StGAmbogIZLS5IAQD2IQCbbmIjv3Sq8rl/AVEw4Sy7s="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "cache.flakehub.com-3:hJuILl5sVK4iKm86JzgdXW12Y2Hwd5G07qKtHTOcDCM="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  inputs = {
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixos-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-hardware.url = "github:nixos/nixos-hardware";
    nixos-hardware.inputs.nixpkgs.follows = "nixos-unstable";
    crane.url = "github:ipetkov/crane";

    # Only here as a `follows` target so transitive `systems` inputs dedupe.
    systems.url = "github:nix-systems/default";
    # Likewise only a `follows` target, for deploy-rs, fnox and mermaid-rs-renderer.
    flake-utils.url = "github:numtide/flake-utils";
    flake-utils.inputs.systems.follows = "systems";

    # Every nixpkgs revision, lazily: `pkgs.multiverse.tip.<pkg>`, `.at "26.05"`, `.version "<pkg>" "<ver>"`.
    multiverse.url = "github:fzakaria/nixpkgs-multiverse";

    # Share package and tooling inputs with the rest of this flake.
    llm-agents.url = "github:numtide/llm-agents.nix";
    # deliberately following numtide nixpkgs to inherit cache
    # llm-agents.inputs.nixpkgs.follows = "nixpkgs";
    llm-agents.inputs.systems.follows = "systems";
    llm-agents.inputs.flake-parts.follows = "flake-parts";

    mr-boxington.url = "github:jdx/mr-boxington";
    mr-boxington.inputs.nixpkgs.follows = "nixpkgs";

    fnox.url = "github:jdx/fnox";
    fnox.inputs.nixpkgs.follows = "nixpkgs";
    fnox.inputs.flake-utils.follows = "flake-utils";
    fnox.inputs.crane.follows = "crane";

    mermaid-rs-renderer.url = "github:1jehuang/mermaid-rs-renderer";
    mermaid-rs-renderer.inputs.nixpkgs.follows = "nixpkgs";
    mermaid-rs-renderer.inputs.flake-utils.follows = "flake-utils";

    nimbus.url = "github:kclejeune/nimbus";
    nimbus.inputs.nixpkgs.follows = "nixpkgs";

    hex-dictation.url = "github:anomalyco/hex";
    hex-dictation.inputs.nixpkgs.follows = "nixos-unstable";
    hex-dictation.inputs.home-manager.follows = "home-manager";

    iets.url = "github:numtide/iets/v0.5.1";
    iets.inputs.nixpkgs.follows = "nixpkgs";
    iets.inputs.crane.follows = "crane";

    smolvm.url = "github:smol-machines/smolvm";
    smolvm.inputs.nixpkgs.follows = "nixpkgs";

    sonora.url = "github:sonorahq/sonora/stable";
    sonora.inputs.nixpkgs.follows = "nixpkgs";
    sonora.inputs.rust-overlay.follows = "rust-overlay";
    sonora.inputs.crane.follows = "crane";

    # Fork: fixes --target-host ssh-ng MaxSessions flooding.
    nh.url = "github:kclejeune/nh/fix/remote-diff-ssh-ng-protocol-mismatch";
    nh.inputs.nixpkgs.follows = "nixpkgs";

    sparkles.url = "github:kclejeune/sparkles";
    sparkles.inputs.nixpkgs.follows = "nixos-unstable";
    sparkles.inputs.flake-parts.follows = "flake-parts";
    sparkles.inputs.rust-overlay.follows = "rust-overlay";
    sparkles.inputs.crane.follows = "crane";

    sheprd.url = "github:sheprd-labs/sheprd";
    sheprd.inputs.nixpkgs.follows = "nixos-unstable";
    sheprd.inputs.rust-overlay.follows = "rust-overlay";

    # Only a `follows` target for inputs that still declare it.
    flake-compat.url = "github:nix-community/flake-compat";

    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";

    terranix.url = "github:terranix/terranix";
    terranix.inputs.nixpkgs.follows = "nixpkgs";
    terranix.inputs.systems.follows = "systems";
    terranix.inputs.flake-parts.follows = "flake-parts";
    terranix.inputs.import-tree.follows = "import-tree";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs";

    git-hooks.url = "github:cachix/git-hooks.nix";
    git-hooks.inputs.nixpkgs.follows = "nixpkgs";
    git-hooks.inputs.flake-compat.follows = "flake-compat";

    darwin.url = "github:lnl7/nix-darwin";
    darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:Mic92/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    deploy-rs.url = "github:serokell/deploy-rs";
    deploy-rs.inputs.nixpkgs.follows = "nixpkgs";
    deploy-rs.inputs.flake-compat.follows = "flake-compat";
    deploy-rs.inputs.utils.follows = "flake-utils";

    # `follows` is lockfile hygiene only; modules/nixos/comin.nix builds comin from the host's nixpkgs.
    comin.url = "github:nlewo/comin";
    comin.inputs.nixpkgs.follows = "nixpkgs";
    comin.inputs.treefmt-nix.follows = "treefmt-nix";
    comin.inputs.flake-compat.follows = "flake-compat";

    lanzaboote.url = "github:nix-community/lanzaboote/v1.2.0";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";
    lanzaboote.inputs.pre-commit.follows = "git-hooks";
    # lanzaboote's pin still uses the deprecated stdenv.isLinux/isDarwin.
    lanzaboote.inputs.rust-overlay.follows = "rust-overlay";
    rust-overlay.url = "github:oxalica/rust-overlay";
    rust-overlay.inputs.nixpkgs.follows = "nixpkgs";

    # Pinned to upstream legacy-v4 (the last Quickshell/QML branch; v5 is a C++
    # rewrite). Local patches in modules/home/assets/noctalia/ carry restartAuth
    # and the Bluetooth resume fix, and modules/home/hyprland.nix patches the
    # quickshell PAM free() crash.
    noctalia.url = "github:noctalia-dev/noctalia-shell/legacy-v4";
    # Qt 6.12 breaks this pinned Noctalia/Quickshell; keep its working Qt until updated.
    noctalia.inputs.nixpkgs.url = "github:nixos/nixpkgs/6510408d147d8c5e6d76043e899e9251756f6a75";
    noctalia.inputs.noctalia-qs.inputs.treefmt-nix.follows = "treefmt-nix";

    # Keep upstream's nixpkgs so luciole hits the noctalia binary cache.
    luciole.url = "github:noctalia-dev/luciole";

    base16.url = "github:SenchoPens/base16.nix";
    tinted-schemes = {
      url = "github:tinted-theming/schemes";
      flake = false;
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } (
      {
        self,
        config,
        lib,
        ...
      }:
      let
        mkNixos =
          modules:
          inputs.nixos-unstable.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = {
              inherit self inputs;
              nixpkgs = inputs.nixos-unstable;
            };
            modules = [
              config.flake.nixosModules.host-baseline
              config.flake.nixosModules.default
            ]
            ++ modules;
          };

        # `extra` sits between the desktop stack and the overlay networks so module
        # order, and thus every drvPath, stays stable.
        mkDesktop =
          {
            hardware,
            host,
            extra ? [ ],
          }:
          mkNixos (
            hardware
            ++ [
              config.flake.nixosModules.desktop
              config.flake.nixosModules.personal-apps
              config.flake.nixosModules.profile-personal
              config.flake.nixosModules.personal-monitoring
            ]
            ++ extra
            ++ [
              config.flake.nixosModules.tailscale
              config.flake.nixosModules.netbird
              host
            ]
          );

        mkHomelab = modules: mkNixos ([ config.flake.nixosModules.homelab-node ] ++ modules);

        headlessHosts = [
          "gateway"
          "haven"
          "forge"
          "vault"
          "atlas"
        ];

        inherit (import ./modules/_lib.nix) mkNixpkgsArgs;
      in
      {
        imports = [
          inputs.home-manager.flakeModules.home-manager
          inputs.treefmt-nix.flakeModule
          inputs.git-hooks.flakeModule
          inputs.terranix.flakeModule
          (inputs.import-tree ./modules)
          # CI build set, kept out of `checks` so nix-fast-build can target it alone.
          (inputs.flake-parts.lib.mkTransposedPerSystemModule {
            name = "cacheable";
            option = lib.mkOption {
              type = lib.types.lazyAttrsOf lib.types.package;
              default = { };
            };
            file = ./flake.nix;
          })
          # flake-parts doesn't declare these; without it modules/darwin/ entries collide.
          {
            options.flake.darwinModules = lib.mkOption {
              type = lib.types.lazyAttrsOf lib.types.unspecified;
              default = { };
            };
            options.flake.lib = lib.mkOption {
              type = lib.types.lazyAttrsOf lib.types.unspecified;
              default = { };
            };
          }
        ];

        systems = [
          "x86_64-linux"
          "aarch64-linux"
          "aarch64-darwin"
        ];

        flake.nixosConfigurations = {
          phil = mkDesktop {
            hardware = [
              inputs.nixos-hardware.nixosModules.lenovo-thinkpad-t460s
              config.flake.nixosModules.hardware-thinkpad-t460s
            ];
            host = {
              networking.hostName = "phil";
              hm.imports = [ config.flake.homeModules.hyprland-host-phil ];
            };
          };

          wally = mkDesktop {
            hardware = [
              inputs.nixos-hardware.nixosModules.dell-precision-5570
              config.flake.nixosModules.hardware-precision-5570
            ];
            extra = [
              config.flake.nixosModules.secure-boot
              config.flake.nixosModules.tpm-unlock
            ];
            host = {
              networking.hostName = "wally";
              hm.imports = [ config.flake.homeModules.displays-5570-home ];
              # A 460 GB disk that runs gates; see homelab-node.nix.
              hm.programs.mr-boxington.settings.gc = {
                max_total_size = "150GiB";
                min_free_size = "75GiB";
              };
            };
          };

          stanley = mkDesktop {
            hardware = [
              inputs.nixos-hardware.nixosModules.framework-intel-core-ultra-series3
              config.flake.nixosModules.hardware-framework-13-pro
            ];
            extra = [
              config.flake.nixosModules.secure-boot
              config.flake.nixosModules.tpm-unlock
            ];
            host = {
              networking.hostName = "stanley";
              # cage starts at 1x; match the session's eDP-1 scale.
              services.greeter.outputScales.eDP-1 = 2;
              hm.imports = [ config.flake.homeModules.displays-framework-13-home ];
              # The shared action store alone outgrew 200 GiB, which left managed targets
              # no budget, so every hourly collection removed each worktree's idle target.
              # A 1.8 TB disk with many lane worktrees can afford the room.
              hm.programs.mr-boxington.settings.gc.max_total_size = "450GiB";

              # The old 8 GiB swap LV could not hold a hibernation image of this 30 GiB machine,
              # so upower's critical-battery hybrid sleep failed with ENOSPC and fell back to a
              # suspend that drained the battery. A swap file sized past RAM replaces it.
              swapDevices = [
                {
                  device = "/var/lib/swapfile";
                  size = 40 * 1024;
                }
              ];
              # The systemd initrd resumes from the swap file through the HibernateLocation
              # EFI variable that systemd-sleep writes, so no resume_offset is needed.
              # Hibernate rather than hybrid-sleep at critical battery, with time to write it.
              services.upower = {
                percentageLow = 15;
                percentageCritical = 8;
                percentageAction = 6;
                criticalPowerAction = "Hibernate";
              };
            };
          };

          gateway = mkNixos [
            config.flake.nixosModules.hetzner

            config.flake.nixosModules.gateway
            config.flake.nixosModules.profile-personal

            config.flake.nixosModules.nix-ld

            config.flake.nixosModules.tailscale
            config.flake.nixosModules.netbird
            config.flake.nixosModules.subnet-router
            config.flake.nixosModules.tailscale-server
            config.flake.nixosModules.beszel-agent

            config.flake.nixosModules.comin
          ];

          haven = mkHomelab [ config.flake.nixosModules.haven ];

          forge = mkHomelab [
            config.flake.nixosModules.forge
            config.flake.nixosModules.avahi
            config.flake.nixosModules.airprint
            config.flake.nixosModules.backup
          ];

          vault = mkHomelab [
            config.flake.nixosModules.vault
            config.flake.nixosModules.rustfs
            config.flake.nixosModules.sparkles
            config.flake.nixosModules.smtp
            config.flake.nixosModules.trek
            # backup needs real restic/* in secrets/vault.yaml; enable once set.
            # config.flake.nixosModules.backup
          ];

          atlas = mkHomelab [
            config.flake.nixosModules.atlas
            # backup needs real restic/* in secrets/atlas.yaml; enable once set.
            # config.flake.nixosModules.backup
          ];
        };

        # Root SSH is off, so deploy as the user with sudo (pam_rssh).
        flake.deploy.nodes =
          let
            mkNode = subdomain: host: {
              hostname = "${host}.${subdomain}";
              sshUser = "kclejeune";
              user = "root";
              sshOpts = [
                "-o"
                "StrictHostKeyChecking=accept-new"
              ];
              profiles.system.path =
                inputs.deploy-rs.lib.x86_64-linux.activate.nixos
                  config.flake.nixosConfigurations.${host};
            };
          in
          lib.genAttrs (builtins.attrNames config.flake.nixosConfigurations) (
            mkNode config.flake.lib.site.tailnetDomain
          );

        flake.darwinConfigurations = lib.mergeAttrsList (
          lib.map (system: {
            "kclejeune@${system}" = inputs.darwin.lib.darwinSystem {
              inherit system;
              specialArgs = {
                inherit self inputs;
                inherit (inputs) nixpkgs;
              };
              modules = [
                inputs.determinate.darwinModules.default
                inputs.home-manager.darwinModules.home-manager

                config.flake.darwinModules.default

                config.flake.darwinModules.profile-personal
                config.flake.darwinModules.apps
              ];
            };
          }) [ "aarch64-darwin" ]
        );

        flake.homeConfigurations = lib.mergeAttrsList (
          lib.map
            (
              system:
              let
                isDarwin = lib.hasSuffix "darwin" system;
                username = "kclejeune";
                homeDirectory = "${if isDarwin then "/Users" else "/home"}/${username}";
              in
              {
                "kclejeune@${system}" = inputs.home-manager.lib.homeManagerConfiguration {
                  pkgs = import inputs.nixpkgs ({ inherit system; } // mkNixpkgsArgs { inherit self; });
                  extraSpecialArgs = {
                    inherit self inputs;
                    inherit (inputs) nixpkgs;
                  };
                  modules = [
                    config.flake.homeModules.default
                    config.flake.homeModules.profile-personal
                    (
                      { pkgs, ... }:
                      {
                        nix.package = pkgs.nix;
                        home = { inherit username homeDirectory; };
                      }
                    )
                  ];
                };
              }
            )
            [
              "x86_64-linux"
              "aarch64-linux"
              "aarch64-darwin"
            ]
        );

        # Resolve through `final`: self.packages would recurse via perSystem's pkgs.
        flake.overlays = {
          default = final: prev: {
            determinate-nixd = inputs.determinate.packages.${prev.stdenv.hostPlatform.system}.default;
            nix = inputs.determinate.inputs.nix.packages.${prev.stdenv.hostPlatform.system}.default;
            multiverse = inputs.multiverse.lib.mkMultiverse {
              system = prev.stdenv.hostPlatform.system;
              config = {
                inherit (prev.config) allowUnfree allowBroken allowUnsupportedSystem;
              };
            };
            mvs = inputs.multiverse.packages.${prev.stdenv.hostPlatform.system}.mvs;

            rustfs = prev.rustfs.overrideAttrs (old: {
              # RustFS's release profile exhausts the GitHub runner while several
              # large crates and the final LTO link overlap. Bound compilation
              # concurrency and disable LTO for this package to cap peak memory.
              env = (old.env or { }) // {
                CARGO_BUILD_JOBS = "2";
                CARGO_PROFILE_RELEASE_LTO = "false";
                CARGO_PROFILE_RELEASE_CODEGEN_UNITS = "16";
              };
            });

            # These releases are ahead of the primary nixpkgs inputs.
            inherit (final.multiverse.tip) brave tailscale;

            # The proxy moved its version variables into package main; the
            # shared NetBird ldflags still target the old version package.
            netbird-proxy = prev.netbird-proxy.overrideAttrs (oldAttrs: {
              ldflags = (oldAttrs.ldflags or [ ]) ++ [
                "-X main.Version=${prev.netbird-proxy.version}"
                "-X main.Commit=nixpkgs"
                "-X main.BuildDate=reproducible"
              ];
            });

            # The full collection stays namespaced; selected tools also replace nixpkgs versions.
            llm-agents = inputs.llm-agents.packages.${prev.stdenv.hostPlatform.system};

            # Upstream renames the binary to `opencode2` to coexist with v1, which no
            # host uses; restore the original name. Throws if upstream's phases change.
            opencode = final.llm-agents.opencode2.overrideAttrs (
              old:
              let
                rename =
                  from: to: s:
                  if final.lib.hasInfix from s then
                    builtins.replaceStrings [ from ] [ to ] s
                  else
                    throw "opencode overlay: '${from}' not found; recheck llm-agents opencode2";
              in
              {
                pname = "opencode";
                installPhase = rename "$out/bin/opencode2" "$out/bin/opencode" old.installPhase;
                postFixup = final.lib.optionalString final.stdenv.hostPlatform.isLinux (
                  rename ".opencode2-wrapped" ".opencode-wrapped" old.postFixup
                );
                postInstallCheck = rename "$out/bin/opencode2" "$out/bin/opencode" old.postInstallCheck;
                meta = old.meta // {
                  mainProgram = "opencode";
                };
              }
            );
            inherit (final.llm-agents)
              antigravity-cli
              beads
              ccusage
              claude-code
              codex
              crush
              gemini-cli
              ;

            # Keep ChatGPT from registering itself as a web browser on Linux.
            chatgpt =
              if final.stdenv.hostPlatform.isLinux then
                final.llm-agents.chatgpt.override {
                  chatgpt-unwrapped = final.llm-agents.chatgpt.unwrapped.overrideAttrs (old: {
                    postInstall = (old.postInstall or "") + ''
                      substituteInPlace $out/share/applications/chatgpt.desktop \
                        --replace-fail 'x-scheme-handler/http;' "" \
                        --replace-fail 'x-scheme-handler/https;' ""
                    '';
                  });
                }
              else
                final.llm-agents.chatgpt;
            arbitre = final.callPackage ./pkgs/arbitre/package.nix { };
            boat = final.callPackage ./pkgs/boat/package.nix { };
            cb = final.callPackage ./pkgs/cb/package.nix { };
            everystate = final.callPackage ./pkgs/everystate/package.nix { };
            instabox = final.callPackage ./pkgs/instabox/package.nix { };
            lizard-cli = final.callPackage ./pkgs/lizard-cli/package.nix { };
            sem-cli = final.callPackage ./pkgs/sem-cli/package.nix { };
            tpm-keyring-unlock = final.callPackage ./pkgs/tpm-keyring-unlock/package.nix { };
            traceway = final.callPackage ./pkgs/traceway/package.nix { };
            traceway-cli = final.traceway.cli;
            # Upstream's derivation ships no shell completions.
            mbx = inputs.mr-boxington.packages.${prev.stdenv.hostPlatform.system}.mbx.overrideAttrs (old: {
              nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.installShellFiles ];
              postInstall =
                (old.postInstall or "")
                + final.lib.optionalString (final.stdenv.buildPlatform.canExecute final.stdenv.hostPlatform) ''
                  installShellCompletion --cmd mbx \
                    --bash <($out/bin/mbx completion bash) \
                    --fish <($out/bin/mbx completion fish) \
                    --zsh <($out/bin/mbx completion zsh)
                '';
            });
            nimbus = inputs.nimbus.packages.${prev.stdenv.hostPlatform.system}.nimbus;
            # Tracks upstream master; nixpkgs trails releases by several minors.
            fnox =
              let
                upstream = inputs.fnox.packages.${prev.stdenv.hostPlatform.system}.default;
              in
              # Darwin's strip can hang on the binary signed during installPhase.
              if prev.stdenv.hostPlatform.isDarwin then
                upstream.overrideAttrs { dontStrip = true; }
              else
                upstream;
            # Provides the `mmdr` CLI; not in nixpkgs.
            mermaid-rs-renderer =
              inputs.mermaid-rs-renderer.packages.${prev.stdenv.hostPlatform.system}.default;
            # nixpkgs.hex is an unrelated hex-dump tool.
            hex-dictation =
              inputs.hex-dictation.packages.${prev.stdenv.hostPlatform.system}.default.overrideAttrs
                (old: {
                  # Keep the stream test's level samples out of subscription pruning.
                  patches = (old.patches or [ ]) ++ [ ./pkgs/hex-dictation/stream-test-levels.patch ];
                });
            smolvm = inputs.smolvm.packages.${prev.stdenv.hostPlatform.system}.default;
            sheprd = inputs.sheprd.packages.${prev.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
              buildInputs = (old.buildInputs or [ ]) ++ [ final.sqlite ];
            });
            sonora = inputs.sonora.packages.${prev.stdenv.hostPlatform.system}.default;
            nh =
              let
                inherit (prev.stdenv.hostPlatform) system;
                # Use the same nixpkgs as the fork on every host.
                pkgs = inputs.nixpkgs.legacyPackages.${system};
              in
              inputs.nh.packages.${system}.default.overrideAttrs (old: {
                # nixpkgs requires the Rust crates to link these system libraries.
                nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.pkg-config ];
                buildInputs = (old.buildInputs or [ ]) ++ [
                  pkgs.aws-lc
                  pkgs.sqlite
                  pkgs.zstd
                ];
              });
            sparkles = inputs.sparkles.packages.${prev.stdenv.hostPlatform.system}.default;

            # TestVersionWithoutHostname invokes sandbox-exec, which fails inside
            # the Nix Darwin sandbox. Merge with nixpkgs' existing -skip pattern
            # because Go's -skip flag keeps only its last occurrence.
            flyctl =
              if final.stdenv.hostPlatform.isDarwin then
                prev.flyctl.overrideAttrs (old: {
                  checkFlags =
                    let
                      existing = old.checkFlags or [ ];
                      skipFlag = final.lib.findFirst (final.lib.hasPrefix "-skip=") null existing;
                      withoutSkip = final.lib.filter (f: !final.lib.hasPrefix "-skip=" f) existing;
                      pattern =
                        if skipFlag == null then
                          "TestVersionWithoutHostname"
                        else
                          "${final.lib.removePrefix "-skip=" skipFlag}|TestVersionWithoutHostname";
                    in
                    withoutSkip ++ [ "-skip=${pattern}" ];
                })
              else
                prev.flyctl;

            # Tight wall-clock bounds do not hold on the resource-constrained
            # macOS runner. Drop these once upstream gates them on Darwin.
            worktrunk = prev.worktrunk.overrideAttrs (old: {
              checkFlags =
                (old.checkFlags or [ ])
                ++ final.lib.optionals final.stdenv.hostPlatform.isDarwin [
                  "--skip=shell_exec::tests::test_cmd_timeout_bounds_wall_clock_with_surviving_grandchild"
                  "--skip=shell_exec::tests::test_cmd_timeout_keeps_native_interrupt_with_pipe_holding_descendant"
                  "--skip=shell_exec::tests::test_sensitive_captured_output"
                ];
            });

            iets = inputs.iets.packages.${prev.stdenv.hostPlatform.system}.default;

            pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
              # pyinfra 3.9.2 pins python-dateutil<3,>2 while nixpkgs has 4.0.0.
              # Drop once nixpkgs relaxes the constraint or bumps pyinfra.
              (_: pyprev: {
                pyinfra =
                  if pyprev.pyinfra.version == "3.9.2" then
                    pyprev.pyinfra.overridePythonAttrs (old: {
                      pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "python-dateutil" ];
                    })
                  else
                    pyprev.pyinfra;
              })
            ];

            # The wheel's dist-info is named `cmakelang`, not `cmake-format`.
            # Drop once nixpkgs fixes the pname or disables the metadata check.
            cmake-format =
              if prev.cmake-format.version == "0.6.13" then
                prev.cmake-format.overrideAttrs { dontCheckPythonMetadata = true; }
              else
                prev.cmake-format;

            # Force every launch path (desktop entry, URL handler and shell) to
            # use the unlocked GNOME Keyring instead of Chromium's basic store.
            vscode =
              if final.stdenv.hostPlatform.isLinux then
                prev.vscode.override { commandLineArgs = "--password-store=gnome-libsecret"; }
              else
                prev.vscode;
            claude-desktop =
              if final.stdenv.hostPlatform.isLinux then
                final.llm-agents.claude-desktop.override { commandLineArgs = "--password-store=gnome-libsecret"; }
              else
                final.llm-agents.claude-desktop;
            luciole = inputs.luciole.packages.${prev.stdenv.hostPlatform.system}.default;
          };
        };

        perSystem =
          {
            config,
            pkgs,
            system,
            self',
            ...
          }:
          let
            filterSystem = lib.filterAttrs (_: drv: drv.pkgs.stdenv.hostPlatform.system == system);
          in
          {
            _module.args.pkgs =
              let
                args = mkNixpkgsArgs { inherit self; };
              in
              import inputs.nixpkgs {
                inherit system;
                inherit (args) config;
                overlays = [ inputs.deploy-rs.overlays.default ] ++ args.overlays;
              };

            packages = {
              inherit (pkgs)
                arbitre
                boat
                cb
                everystate
                instabox
                lizard-cli
                mbx
                mvs
                sem-cli
                nimbus
                smolvm
                ;
            }
            // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
              inherit (pkgs) luciole tpm-keyring-unlock traceway;
            };

            legacyPackages = pkgs;

            devShells.default = pkgs.mkShell {
              packages =
                (builtins.attrValues {
                  inherit (pkgs)
                    bashInteractive
                    fd
                    ripgrep
                    uv
                    nh
                    nix-fast-build
                    nix-update
                    nimbus
                    gh
                    mvs
                    nurl
                    nvd
                    sops
                    ssh-to-age
                    ;
                  inherit (pkgs.deploy-rs) deploy-rs;
                })
                ++ config.pre-commit.settings.enabledPackages
                ++ (lib.attrValues config.treefmt.build.programs)
                ++ (lib.attrValues (
                  removeAttrs config.packages [
                    "arbitre" # Already provided by treefmt.
                    "luciole"
                    "tpm-keyring-unlock"
                    "traceway"
                  ]
                ));
              shellHook = config.pre-commit.installationScript;
            };

            # Every host's drvPath as JSON; diff before/after to prove a refactor is a no-op.
            apps.drvs = {
              type = "app";
              program = lib.getExe (
                pkgs.writeShellApplication {
                  name = "drvs";
                  # getFlake + --impure so darwin configs evaluate from Linux.
                  text = ''
                    exec nix eval --json --no-warn-dirty --impure --expr "
                      let
                        f = builtins.getFlake \"git+file://$PWD\";
                        top = builtins.mapAttrs (_: c: c.config.system.build.toplevel.drvPath);
                      in {
                        nixos = top f.nixosConfigurations;
                        darwin = top f.darwinConfigurations;
                        home = builtins.mapAttrs (_: c: c.activationPackage.drvPath) f.homeConfigurations;
                      }"
                  '';
                }
              );
            };

            # No args deploys headless hosts; scope with `nix run .#deploy -- '.#wally'`.
            apps.deploy = {
              type = "app";
              program = lib.getExe (
                pkgs.writeShellApplication {
                  name = "deploy";
                  runtimeInputs = [ pkgs.deploy-rs.deploy-rs ];
                  text = ''
                    # deploy-rs's built-in pre-check runs a full `nix flake check`
                    # over the ENTIRE flake (every system + host) on each deploy
                    # — slow, unscoped, and it hides deploy progress until it
                    # finishes. Skip it here (deploy-rs still builds each node's
                    # profile, so what's deployed is validated); run `nix flake
                    # check`, or plain `deploy` from `nix develop`, for the full
                    # gate.
                    # Default to headless hosts when no target is given; laptops
                    # must be targeted explicitly (e.g. `.#wally`).
                    if [ "$#" -eq 0 ]; then
                      set -- --targets ${lib.concatMapStringsSep " " (h: ".#${h}") headlessHosts}
                    fi
                    exec deploy --skip-checks "$@"
                  '';
                }
              );
            };

            treefmt = {
              programs = {
                actionlint = {
                  enable = true;
                  package = pkgs.arbitre;
                };
                statix.enable = true;
                deadnix = {
                  enable = true;
                  no-lambda-arg = true;
                };
                nixfmt.enable = true;
                oxfmt.enable = true;
                ruff-check.enable = true;
                ruff-format.enable = true;
                shellcheck.enable = true;
                shfmt.enable = true;
                stylua.enable = true;
              };

              settings.excludes = [
                ".envrc"
                ".env"
                ".vscode/*.json"
                "**/Spoons/**/*.json"
                "**/zed/**/*.json"
              ];
              settings.on-unmatched = "info";
              # Lint fixers rewrite code; let nixfmt run after them so output is stable.
              settings.formatter.statix.priority = -2;
              settings.formatter.deadnix.priority = -1;
              settings.formatter.ruff-check.options = [
                # sort imports
                "--extend-select"
                "I"
              ];
            };

            pre-commit = {
              settings.package = pkgs.prek;
              settings.hooks.treefmt = {
                enable = true;
                pass_filenames = false;
                settings.no-cache = false;
              };
            };

            cacheable =
              (lib.mapAttrs' (name: cfg: lib.nameValuePair "${name}_home" cfg.activationPackage) (
                filterSystem self.homeConfigurations
              ))
              // (lib.mapAttrs (_: cfg: cfg.config.system.build.toplevel) (
                filterSystem (self.darwinConfigurations // self.nixosConfigurations)
              ))
              // self'.devShells
              # Both deploy-rs checks pull in the wrapped deploy profiles.
              # Comin uses the system closures above.
              // builtins.removeAttrs self'.checks [
                "deploy-activate"
                "deploy-schema"
              ];
            # Every deploy node is x86_64-linux.
            checks = lib.optionalAttrs (system == "x86_64-linux") (
              pkgs.deploy-rs.lib.deployChecks self.deploy
              // {
                update-packages =
                  pkgs.runCommand "test-update-packages"
                    {
                      UPDATER = ./.github/update-packages.py;
                    }
                    ''
                      ${lib.getExe pkgs.python3} ${./.github/tests/test_updates.py}
                      touch "$out"
                    '';
                migrations =
                  let
                    home = self.nixosConfigurations.wally.config.home-manager.users.kclejeune;
                    trek = self.nixosConfigurations.vault.config.systemd.services.podman-trek;
                  in
                  pkgs.runCommand "test-migrations"
                    {
                      T3_SCRIPT = pkgs.writeText "t3-activation" home.home.activation.t3DesktopLocal.data;
                      TREK_SCRIPT = lib.last trek.serviceConfig.ExecStartPre;
                    }
                    ''
                      ${lib.getExe pkgs.python3} ${./.github/tests/test_migrations.py}
                      touch "$out"
                    '';
              }
            );
          };
      }
    );
}
