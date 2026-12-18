#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

release=$(github_latest_release "locez/bilihud")
latest_version=$(release_version "$release")
prepare_version_update "$latest_version"

candidate_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$dummy_sha256" \
  '{ version: $version, hash: $hash }')
source_hash=$(discover_build_hash "$candidate_data" "source hash")

version_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$source_hash" \
  '{ version: $version, hash: $hash }')
finish_update "$version_data" "$latest_version"
