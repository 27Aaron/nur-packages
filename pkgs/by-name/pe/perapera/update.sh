#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

readonly assets=(
  "aarch64-darwin:perapera-darwin-arm64"
  "aarch64-linux:perapera-linux-arm64"
  "x86_64-linux:perapera-linux-amd64"
)

release=$(github_latest_release "27Aaron/PeraPera")
latest_version=$(release_version "$release")
prepare_version_update "$latest_version"

hashes=$(github_release_sri_hashes "$release" "${assets[@]}")

version_data=$(jq --exit-status --null-input \
  --arg version "$latest_version" \
  --argjson hashes "$hashes" \
  '{ version: $version, hashes: $hashes }')
finish_update "$version_data" "$latest_version"
