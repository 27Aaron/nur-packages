{
  curl,
  fetchurl,
  lib,
  stdenvNoCC,
  versionData ? builtins.fromJSON (builtins.readFile ./hashes.json),
}:

let
  inherit (stdenvNoCC.hostPlatform) system;

  targets = {
    aarch64-darwin = "aarch64-apple-darwin";
    aarch64-linux = "aarch64-unknown-linux-musl";
    x86_64-linux = "x86_64-unknown-linux-musl";
  };

  target = targets.${system} or (throw "mimotion has no release asset for ${system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "mimotion";
  inherit (versionData) version;

  src = fetchurl {
    url = "https://github.com/27Aaron/Mimotion/releases/download/v${finalAttrs.version}/mimotion-v${finalAttrs.version}-${target}.tar.gz";
    hash =
      versionData.hashes.${system}
        or (throw "mimotion has no recorded hash for ${system}; run its updater");
  };

  sourceRoot = ".";
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm0755 mimotion "$out/bin/mimotion"
    install -Dm0644 LICENSE "$out/share/licenses/mimotion/LICENSE"

    runHook postInstall
  '';

  # The binary exposes no --version flag; verify it boots, serves the embedded
  # frontend, and reports its version on /api/health.
  doInstallCheck = true;
  nativeInstallCheckInputs = [ curl ];
  installCheckPhase = ''
    runHook preInstallCheck

    export MIMOTION_HOST=127.0.0.1
    export PORT=18965
    export DATABASE_URL="$(mktemp -d)/mimotion.db"
    export JWT_SECRET="0123456789abcdef0123456789abcdef"
    export ENCRYPTION_KEY="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
    export ADMIN_USERNAME=admin
    export ADMIN_PASSWORD=check-password

    "$out/bin/mimotion" &
    server_pid=$!
    trap 'kill "$server_pid" 2>/dev/null || true' EXIT

    for _ in $(seq 1 30); do
      if curl -fsS "http://127.0.0.1:$PORT/api/health" >/dev/null 2>&1; then
        break
      fi
      sleep 1
    done
    health=$(curl -fsS "http://127.0.0.1:$PORT/api/health")
    grep -q '"status":"ok"' <<<"$health"
    grep -q "\"version\":\"${finalAttrs.version}\"" <<<"$health"
    curl -fsS "http://127.0.0.1:$PORT/" | grep -qi '<!doctype html>'

    runHook postInstallCheck
  '';

  meta = {
    description = "Self-hosted Xiaomi/Zepp auto step counter service";
    homepage = "https://github.com/27Aaron/Mimotion";
    changelog = "https://github.com/27Aaron/Mimotion/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    mainProgram = "mimotion";
    platforms = builtins.attrNames targets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
