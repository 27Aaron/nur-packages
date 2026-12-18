{
  pkgs ? import <nixpkgs> { },
}:
let
  inherit (pkgs) lib;
  inherit (builtins)
    attrValues
    filter
    isAttrs
    map
    ;
  inherit (lib) isDerivation;
  reservedNames = import ./support/reserved-names.nix;
  repository = builtins.removeAttrs (import ./default.nix { inherit pkgs; }) reservedNames;

  isAvailable =
    package: !(package.meta.broken or false) && lib.meta.availableOn pkgs.stdenv.hostPlatform package;
  isFree =
    package:
    let
      licenseFromMeta = package.meta.license or [ ];
      licenseList = if builtins.isList licenseFromMeta then licenseFromMeta else [ licenseFromMeta ];
    in
    licenseList != [ ] && builtins.all (license: isAttrs license && license.free or false) licenseList;
  isBuildable = package: isAvailable package && isFree package;
  isCacheable = package: isFree package && !(package.preferLocalBuild or false);
  shouldRecurse = package: isAttrs package && package.recurseForDerivations or false;

  flattenPackages =
    packages:
    let
      flatten =
        package:
        if shouldRecurse package then
          flattenPackages package
        else if isDerivation package then
          [ package ]
        else
          [ ];
    in
    builtins.concatMap flatten (attrValues packages);
  outputsOf = package: map (output: package.${output}) package.outputs;
  additionalCachePathsOf = package: package.cachePaths or [ ];
in
rec {
  buildPkgs = filter isBuildable (flattenPackages repository);
  cachePkgs = filter isCacheable buildPkgs;
  buildOutputs = builtins.concatMap outputsOf buildPkgs;
  cacheOutputs = builtins.concatMap outputsOf cachePkgs;
  cachePaths = cacheOutputs ++ builtins.concatMap additionalCachePathsOf buildPkgs;
}
