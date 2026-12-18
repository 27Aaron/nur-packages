{
  fetchurl,
  lib,
  stdenvNoCC,
  versionData ? builtins.fromJSON (builtins.readFile ./hashes.json),
}:

let
  inherit (stdenvNoCC.hostPlatform) system;

  targets = {
    aarch64-darwin = "darwin-arm64";
    aarch64-linux = "linux-arm64";
    x86_64-linux = "linux-amd64";
  };

  target = targets.${system} or (throw "perapera has no release asset for ${system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "perapera";
  inherit (versionData) version;

  src = fetchurl {
    url = "https://github.com/27Aaron/PeraPera/releases/download/v${finalAttrs.version}/perapera-${target}";
    hash =
      versionData.hashes.${system}
        or (throw "perapera has no recorded hash for ${system}; run its updater");
  };

  dontUnpack = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm0755 "$src" "$out/bin/perapera"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    "$out/bin/perapera" --version | grep -F "perapera v${finalAttrs.version} ("
    "$out/bin/perapera" --help >/dev/null

    runHook postInstallCheck
  '';

  meta = {
    description = "Self-hosted reading management platform";
    homepage = "https://github.com/27Aaron/PeraPera";
    changelog = "https://github.com/27Aaron/PeraPera/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    mainProgram = "perapera";
    platforms = builtins.attrNames targets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
