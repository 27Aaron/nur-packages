#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

usage() {
  echo "Usage: $0 [--no-build] [--current-system]" >&2
}

build_mode=true
all_systems=true
while [[ $# -gt 0 ]]; do
  case $1 in
    --no-build)
      build_mode=false
      ;;
    --current-system)
      all_systems=false
      ;;
    *)
      usage
      exit 2
      ;;
  esac
  shift
done

repository_root=$(git rev-parse --show-toplevel)
cd "$repository_root"

readonly flake_ref="path:${repository_root}"

check_eval_failures() {
  local error_log
  local status=0
  error_log=$(mktemp)

  if nix-instantiate --eval checks/eval/discover-broken.nix >/dev/null 2>"$error_log"; then
    echo "Broken file symlink was accepted by discovery" >&2
    status=1
  elif ! grep --extended-regexp --quiet 'broken/(broken|missing)\.nix' "$error_log" \
    || ! grep --extended-regexp --quiet 'No such file or directory|does not exist' "$error_log"; then
    echo "Discovery failed for an unexpected reason:" >&2
    tail -n 120 "$error_log" >&2
    status=1
  fi

  rm -f "$error_log"
  return "$status"
}

check_updaters() {
  local status=0
  local hashes_file
  local package_directory
  local package
  local found_updater
  local update_script
  local git_mode

  shopt -s nullglob
  for hashes_file in pkgs/by-name/*/*/hashes.json; do
    package_directory=$(dirname "$hashes_file")
    package=$(basename "$package_directory")

    found_updater=false
    for update_script in "$package_directory"/update.*; do
      found_updater=true
      if [[ ! -x $update_script ]]; then
        echo "Package update script is not executable on disk: $update_script" >&2
        status=1
      fi
      git_mode=$(git ls-files -s -- "$update_script" | awk '{print $1}')
      if [[ $git_mode != 100755 ]]; then
        echo "Package update script is not executable in Git: $update_script" >&2
        status=1
      fi
    done

    if [[ $found_updater == false ]]; then
      echo "Package '$package' has hashes.json but no update.* script" >&2
      status=1
    fi
  done
  shopt -u nullglob

  return "$status"
}

nix fmt -- --ci
if [[ $all_systems == true ]]; then
  nix flake check "$flake_ref" --no-build --all-systems --no-write-lock-file
elif [[ $build_mode == false ]]; then
  nix flake check "$flake_ref" --no-build --no-write-lock-file
fi
nix run "$flake_ref#update-readme" -- --check

if [[ $build_mode == true ]]; then
  nix flake check "$flake_ref" --no-write-lock-file
fi

check_eval_failures
check_updaters

find scripts checks pkgs/by-name -type f -name '*.sh' -exec bash -n {} +
nixpkgs_path=$(
  nix eval --raw --impure \
    --expr '(builtins.getFlake ("path:" + toString ./.)).inputs.nixpkgs.outPath'
)
# Print counts only: printing large derivation lists can crash Lix.
NIX_PATH="nixpkgs=$nixpkgs_path" nix-instantiate --eval --expr '
  let
    ci = import ./ci.nix { };
    count = builtins.foldl'\'' (
      n: item:
      let
        forced =
          if builtins.isAttrs item && item.type or null == "derivation" then
            item.drvPath
          else
            item;
      in
      builtins.seq forced (n + 1)
    ) 0;
  in
  {
    buildOutputs = count ci.buildOutputs;
    cacheOutputs = count ci.cacheOutputs;
    cachePaths = count ci.cachePaths;
  }
' >/dev/null

git diff --check
git diff --cached --check
