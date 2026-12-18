{ pkgs }:
let
  updateReadme = pkgs.writeShellApplication {
    name = "update-readme";
    runtimeInputs = with pkgs; [
      bash
      coreutils
      diffutils
      gitMinimal
      jq
      nix
      ripgrep
    ];
    text = builtins.readFile ../scripts/update-readme.sh;
  };
in
{
  type = "app";
  program = pkgs.lib.getExe updateReadme;
  meta.description = "Regenerate the package table in README.md";
}
