{
  lib,
  fetchFromGitHub,
  rustPlatform,
  sqlite,
  versionCheckHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "everystate";
  version = "0.4.14";

  src = fetchFromGitHub {
    owner = "mattzcarey";
    repo = "everystate";
    tag = "v${finalAttrs.version}";
    hash = "sha256-hFgqzAWdKWboNVXx5kpODoCIuArvuHW4Vz6PZvbvMvQ=";
  };

  cargoHash = "sha256-OxsR3UV3BG9O8/8w+4bv0YVgHFOgMcudPKlw+PjE2wQ=";

  # `-store sqlite:FILE`. nixpkgs links libsqlite3-sys against the system SQLite.
  buildFeatures = [ "sqlite" ];
  buildInputs = [ sqlite ];

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "TLC-compatible TLA+ model checker that needs no Java";
    homepage = "https://github.com/mattzcarey/everystate";
    changelog = "https://github.com/mattzcarey/everystate/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.mit;
    maintainers = [ ];
    mainProgram = "everystate";
    platforms = lib.platforms.unix;
  };
})
