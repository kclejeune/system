{
  lib,
  fetchFromGitHub,
  rustPlatform,
  pkg-config,
  libgit2,
  libssh2,
  openssl,
  sqlite,
  zlib,
  zstd,
}:

rustPlatform.buildRustPackage rec {
  pname = "sem-cli";
  version = "0.30.1";

  src = fetchFromGitHub {
    owner = "Ataraxy-Labs";
    repo = "sem";
    rev = "v${version}";
    hash = "sha256-YmauBVqS0n3tEfpymicjjmBBiR3TRm1V90wxa6m8d8o=";
  };

  sourceRoot = "${src.name}/crates";

  cargoHash = "sha256-Fn/GURsUWEABjA4TbxE6qe2qo5zn0+GdksJg+RLz8C0=";

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    libgit2
    libssh2
    openssl
    sqlite
    zlib
    zstd
  ];

  doCheck = false;

  meta = with lib; {
    description = "Semantic version control CLI — entity-level diffs on top of git";
    homepage = "https://github.com/Ataraxy-Labs/sem";
    changelog = "https://github.com/Ataraxy-Labs/sem/releases/tag/v${version}";
    license = with licenses; [
      mit
      asl20
    ];
    maintainers = [ ];
    mainProgram = "sem";
    platforms = platforms.unix;
  };
}
