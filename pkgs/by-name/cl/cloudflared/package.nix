{
  fetchurl,
  lib,
  stdenvNoCC,
  versionData ? builtins.fromJSON (builtins.readFile ./hashes.json),
}:

let
  inherit (stdenvNoCC.hostPlatform) isDarwin system;

  assets = {
    aarch64-darwin = "cloudflared-darwin-arm64.tgz";
    aarch64-linux = "cloudflared-linux-arm64";
    x86_64-linux = "cloudflared-linux-amd64";
  };

  asset = assets.${system} or (throw "cloudflared has no release asset for ${system}");
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "cloudflared";
  inherit (versionData) version;

  src = fetchurl {
    url = "https://github.com/cloudflare/cloudflared/releases/download/${finalAttrs.version}/${asset}";
    hash =
      versionData.hashes.${system}
        or (throw "cloudflared has no recorded hash for ${system}; run its updater");
  };

  dontUnpack = !isDarwin;
  sourceRoot = ".";
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    install -Dm0755 ${if isDarwin then "cloudflared" else ''"$src"''} "$out/bin/cloudflared"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    "$out/bin/cloudflared" version | grep -F "cloudflared version ${finalAttrs.version}"
    "$out/bin/cloudflared" --help >/dev/null

    runHook postInstallCheck
  '';

  meta = {
    description = "Client for Cloudflare Tunnel, Access, and DNS over HTTPS";
    homepage = "https://github.com/cloudflare/cloudflared";
    changelog = "https://github.com/cloudflare/cloudflared/releases/tag/${finalAttrs.version}";
    license = lib.licenses.asl20;
    mainProgram = "cloudflared";
    platforms = builtins.attrNames assets;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
