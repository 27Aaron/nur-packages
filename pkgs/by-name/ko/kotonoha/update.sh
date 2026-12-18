#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

release=$(github_latest_release "locez/kotonoha")
latest_version=$(release_version "$release")
prepare_version_update "$latest_version"

source_url="https://github.com/locez/kotonoha/archive/refs/tags/v${latest_version}.tar.gz"
source_hash=$(prefetch_hash "$source_url" unpack)

version_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$source_hash" \
  '{ version: $version, hash: $hash }')
finish_update "$version_data" "$latest_version"
