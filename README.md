# Nix System Configuration

[![build](https://github.com/kclejeune/system/actions/workflows/build.yml/badge.svg)](https://github.com/kclejeune/system/actions/workflows/build.yml)

This repository manages system configurations for all of my macOS, NixOS, and
Linux machines.

## Structure

The flake follows the **dendritic pattern** on top of
[`flake-parts`](https://flake.parts). [`flake.nix`](./flake.nix) holds the
inputs, the concrete host outputs (`nixosConfigurations`,
`darwinConfigurations`, `homeConfigurations`), and the `perSystem` wiring
for overlays, devShell, treefmt, pre-commit, and checks.
[`vic/import-tree`](https://github.com/vic/import-tree) recursively pulls in
every `.nix` file under [`./modules`](./modules); each one self-registers as
a **reusable module body** (`flake.<class>Modules.<name>`). Hosts then
compose those modules by name.

```
modules/
├── _lib.nix   # mkAspect helper (underscore-prefixed, skipped by import-tree)
├── shared/    # cross-class option modules + wiring
│               (primary-user, common-base, nixpkgs-wiring, identity, fonts)
├── nixos/     # flake.nixosModules.<name>
├── darwin/    # flake.darwinModules.<name>
├── home/      # flake.homeModules.<name>  (includes assets/ for non-Nix files)
└── profiles/  # identity profiles registered across all three classes
```

Each module file inlines its body directly — a file like `modules/nixos/hyprland.nix`
both registers `flake.nixosModules.hyprland` and contains the full compositor
configuration. Cross-module references go through `config.flake.<class>Modules.<name>`
so `hm.imports = [ config.flake.homeModules.hyprland ]` in the NixOS module is
how the home-manager side of Hyprland is pulled in when Hyprland is enabled.

Non-Nix assets that aren't flake-parts modules live in `secrets/`,
`pkgs/` (custom packages), and
`modules/home/assets/{dotfiles,nvim,yazi}/` (source-path references for
the corresponding home modules).

### GitHub Actions

Treefmt’s `actionlint` formatter runs Arbitre on workflows. Run `arbitre`
inside `nix develop` or `nix run .#arbitre` to also check local actions and
Dependabot configuration.

### T3 Code

Desktop hosts run the local server inside T3 Code. Let active jobs finish,
quit the app, switch with `nh`, then reopen T3 Code. Home Manager removes
the old worker and restores Local environment.

Closing the main window keeps the local server running. On Linux the
window hides, so launch T3 Code again to bring it back. On macOS reopen
it from the Dock. Use Quit to stop both the app and its server.

On the first switch, activation moves a legacy worker home to `~/.t3` if
the desktop home is missing or points to that worker. With two separate
homes, it only adopts `~/.t3-worker` if the previous service explicitly
used that directory and its database contains threads. An empty database
or unconfirmed worker leaves both homes in place. A running server or
SQLite read error stops the migration without marking it complete.

When adopting a separate worker home, activation fills in missing desktop
login, connection catalog and window settings from the old desktop home,
then archives that home in `~/.t3-desktop-backup.XXXXXXXX/home`. The worker
database and attachments move together. The histories are never merged.

Homelab nodes enable the headless server on `127.0.0.1:3773`. Other servers
using the default Home Manager configuration can opt in with
`hm.services.t3code-worker.enable = true;` in the host module.

On a desktop, that same option runs a separate worker on
`127.0.0.1:43773` with its own `~/.t3-worker`. The app keeps using
`~/.t3`. Disabling the worker later leaves both histories in place.
For a worker that owns `~/.t3` on port 3773 instead, also set
`hm.services.t3code-worker.useDefaultDataDir = true;` and turn off Local
environment in the app before switching.

### CI runners and caches

The [build matrix](./.github/workflows/build.yml) uses dedicated Namespace
profiles. The package updater shares the x86_64 Linux profile. Only jobs on
`master` can publish cache volume changes. PRs can reuse those snapshots.

| Namespace profile     | vCPU | RAM   | Swap | Cache volume |
| --------------------- | ---- | ----- | ---- | ------------ |
| `system-linux-amd64`  | 8    | 32 GB | 8 GB | 100 GB       |
| `system-linux-arm64`  | 8    | 32 GB | 8 GB | 50 GB        |
| `system-darwin-arm64` | 6    | 14 GB | —    | 20 GB        |

[Setup](./.github/actions/setup-nix/action.yml) caches `~/.cache/nix` everywhere
and `/nix` on Linux. On macOS the installer manages its own APFS store.
Nimbus still publishes build outputs to the shared binary cache.

### Updating local packages

[Update local packages](./.github/workflows/update-packages.yml) runs daily
at 09:23 UTC and can also be run manually from Actions on the default branch.
It maintains one open pull request per group when updates are available.
Each run refreshes the same branch and PR. The title shows the old and new
versions for one package or the group, count and package names for several.
The description lists all version changes relative to the default branch.

- **dev** includes Arbitre, Boat, everystate, instabox, lizard-cli,
  sem-cli and tpm-keyring-unlock.
- **infra** includes Traceway and TREK.

Each changed package (or Vault's generated TREK service) must build on
x86_64-linux. Failed updates are excluded and reported as CI failures after
the successful updates are grouped. Review release notes for module or
migration changes before merging.
Dependabot handles flake inputs separately.

The PR publishing step uses the `REPO_ACCESS_TOKEN` Actions secret so full
PR builds start automatically. When rotating it, use a fine-grained personal
access token scoped to this repository with read and write access to
**Contents** and **Pull requests**. The updater leaves branch commits unsigned.
Squash-merge through GitHub so comin can verify the signed commit on `master`.

[packages.toml](./.github/packages.toml) sets a **48-hour cooldown** for both
groups. The updater selects the newest stable version that has been published
for at least that long, even if newer releases are still waiting. It uses
GitHub release publication times or npm version timestamps. For containers,
both the release and the Docker Hub tag's last push must clear the cooldown.
Existing pins are never downgraded.

Set `cooldown` under `[dev]` or `[infra]` or override it in a package table.
Use whole weeks, days, hours, minutes or seconds, such as `"1w"`, `"2d"`,
`"48h"`, `"1d12h"` or `"30m"`. Set `"0s"` to skip only the age check.
The same rules apply to manual runs.

To add a package, expose it in the flake and specify its release source.
For example, this package waits seven days regardless of the group setting.

```toml
[dev.example]
repo = "owner/example"
cooldown = "7d"
```

GitHub tags default to `vX.Y.Z`. Set `tag_prefix` for other prefixes or use
`npm = "package-name"` in place of `repo` for npm.
The default runs `nix-update` against
`pkgs/example/package.nix` and builds `.#example` when the file changes.
Use `file`, `args` and `build` to override the path, pass extra updater
arguments or specify a list of flake outputs to build.

Run one package or a whole group from the repository root on x86_64 Linux
with Python 3.11 or newer and GitHub CLI authenticated:

```bash
python3 .github/update-packages.py --package boat
python3 .github/update-packages.py --group infra
```

Traceway shares a source tree across the backend, CLI and frontend. The
updater checks that both release tags resolve to the same commit, refreshes
the separate Go and npm hashes and builds the backend and CLI.

Boat follows stable `boat-cli-vX.Y.Z` releases on GitHub. The updater reads
the binary hashes for all three platforms and refreshes the license hash.
CI builds the Linux package and runs its version test.

TREK follows the latest stable GitHub release and pins the matching Docker
Hub manifest digest after checking Linux AMD64 support. Review the release
notes for database migrations, backup requirements, OIDC and container
changes before merging. Building the service does not run the container.

On Vault, the first start after the 5.2 upgrade stops the old container
before copying existing data and uploads to `/var/lib/trek/pre-5.2`.
Allow enough free space for both volumes. After verifying login, trips
and attachments, the backup can be removed manually. Leave
`/var/lib/trek/.pre-5.2-checked` in place to prevent another copy.
Fresh installations record the same marker without taking a backup.

Run the offline updater and migration regression tests on x86_64 Linux with
`nix build --no-link .#checks.x86_64-linux.{update-packages,migrations}`.

`cb` is a local script with no upstream version. Flake inputs such as `smolvm`
are maintained through `flake.lock` instead.

### Overlapping nix-darwin and NixOS

nix-darwin and NixOS share identical shell/user/fonts/packages setup via
[`modules/nixos/default.nix`](./modules/nixos/default.nix) and
[`modules/darwin/default.nix`](./modules/darwin/default.nix), with shared
option declarations (`user`, `hm`) and nixpkgs wiring factored into
[`modules/shared/`](./modules/shared).

### Decoupled home-manager configuration

The home-manager configuration is entirely decoupled from NixOS and
nix-darwin. All modules live in [`modules/home/`](./modules/home). For each
NixOS/darwin host they are pulled in via the flake-parts `hm` alias (see
[`modules/shared/primary-user.nix`](./modules/shared/primary-user.nix)),
which forwards `config.hm.*` to `home-manager.users.${config.user.name}.*`.
The same module tree is also exposed as `homeConfigurations` in
[`flake.nix`](./flake.nix) (fanned out across `x86_64-linux`,
`aarch64-linux`, and `aarch64-darwin`) so it is fully usable as a
standalone configuration on any Linux or macOS system via the
`home-manager` CLI.

### User profiles

User "profiles" live in [`modules/profiles`](./modules/profiles); these
modules configure contextual, identity-specific settings such as SSL
certificates or email addresses. Each profile is declared across all three
module classes in a single file via the `mkAspect` helper; currently only
`personal.nix` exists.

## Installing a configuration

### Non-NixOS prerequisite: install the Nix package manager

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install --determinate
```

Skip this step on NixOS, where `nix` is the package manager by default.

## System bootstrapping

### NixOS

NixOS hosts are provisioned remotely with
[nixos-anywhere](https://github.com/nix-community/nixos-anywhere), which
partitions the disk from the host's disko config, builds the system locally
and copies it over SSH.

1. **Pre-generate the host's SSH host key.** sops-nix decrypts secrets with
   it during `nixos-install`, and profile-personal's login password lives in
   `secrets/users.yaml` (`mutableUsers = false`, so there is no fallback).
   Without the key in place at install time the user ends up with no
   password.

   ```bash
   host=<hostname>
   keys=$(mktemp -d)
   install -d -m755 "$keys/etc/ssh"
   ssh-keygen -q -t ed25519 -N "" -C "root@$host" -f "$keys/etc/ssh/ssh_host_ed25519_key"
   ssh-to-age < "$keys/etc/ssh/ssh_host_ed25519_key.pub"
   ```

1. **Enroll the key in sops.** Add the printed age key as `&<hostname>` under
   `keys:` in `.sops.yaml`, reference it in every `creation_rules` entry the
   host needs (at minimum `secrets/users.yaml`), then re-encrypt:

   ```bash
   sops updatekeys secrets/users.yaml
   git add -A
   ```

1. **Boot the target into a NixOS installer ISO** (disable Secure Boot in
   firmware if it won't boot). The minimal ISO has no NetworkManager; join
   Wi-Fi with `sudo systemctl start wpa_supplicant` + `wpa_cli`. Set a
   password with `passwd`, note the IP, and from the provisioning machine:

   ```bash
   ssh-copy-id nixos@<ip>
   ```

   nixos-anywhere copies these `authorized_keys` to root and reconnects as
   root, so key auth is required — a password alone isn't enough.

1. **Install.** Run from an interactive terminal: disko prompts for the LUKS
   passphrase over the SSH tty.

   ```bash
   nix run github:nix-community/nixos-anywhere -- \
     --flake ".#$host" \
     --target-host nixos@<ip> \
     --extra-files "$keys"
   rm -rf "$keys"
   ```

   Add `--no-substitute-on-destination` if the target has LAN access to the
   provisioning machine but no internet uplink. The installer ISO is
   detected, so nothing is downloaded on the target. Check the install
   output for `setting up secrets for users...` with no `Cannot read ssh key` / `failed to decrypt` errors after it.

1. **After first boot**, enroll a FIDO2 key for LUKS unlock:

   ```bash
   sudo systemd-cryptenroll --fido2-device=auto /dev/disk/by-partlabel/disk-main-luks
   ```

**Recovering a host that installed without its secrets** (e.g. no login
password): finish steps 1–2, boot the installer again, and rerun step 4 with
`--disko-mode mount --phases disko,install,reboot`. That unlocks and mounts
the existing disk instead of reformatting it (the log still prints
"Formatting hard drive with disko"; it only asks for the passphrase once),
places the host key and reinstalls.

### Darwin / Linux

Clone this repository into `~/.nixpkgs`:

```bash
git clone https://github.com/kclejeune/system ~/.nixpkgs
```

Bootstrap a new system by using `nh` to activate the config:

```bash
nix run .#nh -- darwin switch .#kclejeune@aarch64-darwin
```

`nh` auto-detects the host and installs nix-darwin or home-manager; override
with `--darwin` or `--home-manager` if needed.
