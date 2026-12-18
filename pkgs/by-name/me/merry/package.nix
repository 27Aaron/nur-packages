{
  fetchurl,
  installShellFiles,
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

  target = targets.${system} or (throw "merry has no release asset for ${system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "merry";
  inherit (versionData) version;

  src = fetchurl {
    url = "https://github.com/locez/merry/releases/download/v${finalAttrs.version}/merry-v${finalAttrs.version}-${target}.tar.gz";
    hash =
      versionData.hashes.${system} or (throw "merry has no recorded hash for ${system}; run its updater");
  };

  nativeBuildInputs = [ installShellFiles ];

  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm0755 merry "$out/bin/merry"
    install -Dm0644 LICENSE-APACHE "$out/share/licenses/merry/LICENSE-APACHE"
    install -Dm0644 LICENSE-MIT "$out/share/licenses/merry/LICENSE-MIT"

    ${lib.optionalString (stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform) ''
      installShellCompletion --cmd merry \
        --bash <("$out/bin/merry" completions bash) \
        --fish <("$out/bin/merry" completions fish) \
        --zsh <("$out/bin/merry" completions zsh)
    ''}

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    "$out/bin/merry" --version | grep -Fx "merry ${finalAttrs.version}"
    "$out/bin/merry" --help >/dev/null

    runHook postInstallCheck
  '';

  meta = {
    description = "Lightweight terminal coding agent powered by a unified Rust runtime";
    homepage = "https://github.com/locez/merry";
    changelog = "https://github.com/locez/merry/releases/tag/v${finalAttrs.version}";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "merry";
    platforms = builtins.attrNames targets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
