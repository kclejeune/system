{
  lib,
  fetchFromGitHub,
  rustPlatform,
  aws-lc,
  pkg-config,
  gitMinimal,
  versionCheckHook,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "arbitre";
  version = "3.2.0";

  src = fetchFromGitHub {
    owner = "jdx";
    repo = "arbitre";
    tag = "v${finalAttrs.version}";
    hash = "sha256-Ub8JLkw7vcxTZ/DPKiA+nrFB3g7PQeaGWOVy+tTbWcM=";
  };

  cargoHash = "sha256-WcpYuNxxDaFYPwqP5mx+trG6RzlDjy7FBavs74shQiY=";
  cargoBuildFlags = [
    "--package"
    "arbitre"
  ];
  cargoTestFlags = [
    "--package"
    "arbitre"
  ];
  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ aws-lc ];
  nativeCheckInputs = [ gitMinimal ];
  # The upstream dry run downloads jdx/workflows, unavailable in the Nix sandbox.
  checkFlags = [ "--skip=own_workflows_plan_and_dry_run" ];
  preCheck = ''export HOME="$TMPDIR"'';

  nativeInstallCheckInputs = [ versionCheckHook ];
  doInstallCheck = true;

  meta = {
    description = "Lint, fix and run GitHub Actions workflows";
    homepage = "https://arbitre.jdx.dev";
    changelog = "https://github.com/jdx/arbitre/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "arbitre";
    platforms = lib.platforms.unix;
  };
})
