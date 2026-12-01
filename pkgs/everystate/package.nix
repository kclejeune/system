{
  lib,
  fetchFromGitHub,
  rustPlatform,
  sqlite,
  versionCheckHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "everystate";
  version = "0.4.6";

  src = fetchFromGitHub {
    owner = "mattzcarey";
    repo = "everystate";
    tag = "v${finalAttrs.version}";
    hash = "sha256-fbX78odQ5eNlOb/9vT6n/Nmm6oo5x9FsDKEp5yWRsvQ=";
  };

  cargoHash = "sha256-VGj7xUymcvzV1hZRIPi2j1hPZnnCN+6jJc4vn3YHtQM=";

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
