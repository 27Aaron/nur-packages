{ pkgs }:
let
  updateSources = pkgs.writeShellApplication {
    name = "update-sources";
    runtimeInputs = with pkgs; [
      bash
      coreutils
      curl
      diffutils
      gitMinimal
      gnused
      jq
      nix
      ripgrep
    ];
    text = builtins.readFile ../scripts/update-sources.sh;
  };
in
{
  type = "app";
  program = pkgs.lib.getExe updateSources;
  meta.description = "Update package versions, hashes, and the README package table";
}
