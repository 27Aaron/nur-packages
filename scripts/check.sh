#!/usr/bin/env bash

# Single entry point for the complete local validation suite. CI runs this
# same script with --current-system: the runner only evaluates and builds
# x86_64-linux. A local run still evaluates every supported system.
#
# --no-build skips the real `nix flake check` build pass and keeps the rest,
# for callers that have already built the affected packages.
# --current-system limits flake checks to the host system. GitHub Actions
# passes it so aarch64-linux and aarch64-darwin are not instantiated in CI.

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

# A broken file symlink must be rejected by discovery, and the rejection must
# come from the fixture path rather than an unrelated evaluation failure.
check_eval_failures() {
  local error_log
  error_log=$(mktemp)

  if nix-instantiate --eval checks/eval/discover-broken.nix >/dev/null 2>"$error_log"; then
    echo "Broken file symlink was accepted by discovery" >&2
    rm -f "$error_log"
    return 1
  fi

  if ! grep --extended-regexp --quiet 'broken/(broken|missing)\.nix' "$error_log" \
    || ! grep --extended-regexp --quiet 'No such file or directory|does not exist' "$error_log"; then
    echo "Discovery failed for an unexpected reason:" >&2
    tail -n 120 "$error_log" >&2
    rm -f "$error_log"
    return 1
  fi

  rm -f "$error_log"
}

# Every package with a hashes.json must ship an update.* script that is
# executable on disk and in the Git index, so daily automation cannot
# silently skip a package whose updater was forgotten.
check_updaters() {
  local status=0
  local hashes_file
  local package_directory
  local package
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
# One import of ci.nix. Walk each list and touch drvPath so the selectors
# are instantiated, but print only the counts. Printing the derivations
# themselves can crash Lix.
NIX_PATH="nixpkgs=$nixpkgs_path" nix-instantiate --eval --expr '
  let
    ci = import ./ci.nix { };
    count = items:
      if items == [ ] then
        0
      else
        let
          head = builtins.head items;
          forced =
            if builtins.isAttrs head && head.type or null == "derivation" then
              head.drvPath
            else
              head;
        in
        builtins.seq forced (1 + count (builtins.tail items));
  in
  {
    buildOutputs = count ci.buildOutputs;
    cacheOutputs = count ci.cacheOutputs;
    cachePaths = count ci.cachePaths;
  }
' >/dev/null

git diff --check
git diff --cached --check
