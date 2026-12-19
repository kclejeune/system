{
  lib,
  fetchFromGitHub,
  rustPlatform,
  sqlite,
  versionCheckHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "everystate";
  version = "0.4.13";

  src = fetchFromGitHub {
    owner = "mattzcarey";
    repo = "everystate";
    tag = "v${finalAttrs.version}";
    hash = "sha256-S5WO+38y3DR47QJAvNSq5s4r4S+A1wsgkKsTMR56H2g=";
  };

  cargoHash = "sha256-96M0WitsEE06x9Keoqi097T51vbwcDRP3SEddvdtSHs=";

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
