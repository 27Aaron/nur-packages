#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

release=$(github_latest_release "cloudflare/cloudflared")
latest_version=$(release_version "$release" '^(?<version>[0-9]+\.[0-9]+\.[0-9]+)$')
prepare_version_update "$latest_version"

source_url="https://github.com/cloudflare/cloudflared/archive/refs/tags/${latest_version}.tar.gz"
source_hash=$(prefetch_hash "$source_url" unpack)

candidate_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$source_hash" \
  --arg vendorHash "$dummy_sha256" \
  '{ version: $version, hash: $hash, vendorHash: $vendorHash }')
vendor_hash=$(discover_build_hash "$candidate_data" "vendorHash")

version_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$source_hash" \
  --arg vendorHash "$vendor_hash" \
  '{ version: $version, hash: $hash, vendorHash: $vendorHash }')
finish_update "$version_data" "$latest_version"
