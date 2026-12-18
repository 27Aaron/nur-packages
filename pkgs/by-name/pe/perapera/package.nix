{
  buildGoLatestModule,
  curl,
  fetchFromGitHub,
  lib,
  runCommand,
  versionData ? builtins.fromJSON (builtins.readFile ./hashes.json),
}:
buildGoLatestModule (finalAttrs: {
  pname = "perapera";
  inherit (versionData) version;

  root = fetchFromGitHub {
    owner = "27Aaron";
    repo = "PeraPera";
    tag = "v${finalAttrs.version}";
    inherit (versionData) hash;
  };

  # Prune to the files the build needs so doc and screenshot changes do not
  # rebuild the package. cleanSourceWith cannot be used here: it validates the
  # fetched store path at evaluation time and fails on a fresh store with
  # "path ... is not valid" because the .drv is not realised yet.
  src = runCommand "perapera-src" { } ''
    mkdir -p $out
    cp -r ${finalAttrs.root}/cmd ${finalAttrs.root}/internal $out/
    install -m 0644 ${finalAttrs.root}/go.mod ${finalAttrs.root}/go.sum \
      ${finalAttrs.root}/LICENSE $out/
  '';

  env.CGO_ENABLED = "0";

  vendorHash = versionData.vendorHash;

  ldflags = [
    "-s"
    "-w"
  ];

  postInstall = ''
    install -Dm644 LICENSE "$out/share/licenses/perapera/LICENSE"
  '';

  # The service exposes no --version flag; verify it boots and serves.
  doInstallCheck = true;
  nativeInstallCheckInputs = [ curl ];
  installCheckPhase = ''
    runHook preInstallCheck

    export PERAPERA_HOST=127.0.0.1
    export PERAPERA_PORT=18964
    export PERAPERA_DB="$(mktemp -d)/perapera.db"

    "$out/bin/perapera" &
    server_pid=$!
    trap 'kill "$server_pid" 2>/dev/null || true' EXIT

    for _ in $(seq 1 30); do
      if curl -fsS "http://127.0.0.1:$PERAPERA_PORT/healthz" >/dev/null 2>&1; then
        break
      fi
      sleep 1
    done
    curl -fsS "http://127.0.0.1:$PERAPERA_PORT/healthz" | grep -q '"status":"ok"'
    curl -fsS "http://127.0.0.1:$PERAPERA_PORT/api/version" | grep -q 'current_version'

    runHook postInstallCheck
  '';

  meta = {
    description = "Self-hosted reading management platform";
    homepage = "https://github.com/27Aaron/PeraPera";
    changelog = "https://github.com/27Aaron/PeraPera/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    mainProgram = "perapera";
    platforms = lib.platforms.unix;
  };
})
