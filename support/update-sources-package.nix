{ pkgs }:
pkgs.writeShellApplication {
  name = "update-sources";
  runtimeInputs = with pkgs; [
    bash
    coreutils
    curl
    diffutils
    gawk
    gitMinimal
    gnugrep
    gnused
    jq
    nix
    ripgrep
  ];
  text = builtins.readFile ../scripts/update-sources.sh;
}
