{ pkgs }:
pkgs.writeShellApplication {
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
}
