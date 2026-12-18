{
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

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    "$out/bin/mimotion" --version | grep -Fx "mimotion ${finalAttrs.version}"
    "$out/bin/mimotion" --help >/dev/null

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
