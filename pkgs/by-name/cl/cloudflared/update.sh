#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

readonly hashes_file="$script_directory/hashes.json"
readonly release_api="https://api.github.com/repos/cloudflare/cloudflared/releases/latest"
readonly package_file="pkgs/by-name/cl/cloudflared/package.nix"

release=$(github_api "$release_api")
latest_version=$(jq --exit-status --raw-output '
  select(.draft == false and .prerelease == false)
  | .tag_name
  | capture("^(?<version>[0-9]+\\.[0-9]+\\.[0-9]+)$").version
' <<<"$release")
current_version=$(jq --exit-status --raw-output .version "$hashes_file")

if [[ $current_version == "$latest_version" ]]; then
  echo "cloudflared is already up to date ($current_version)"
  exit 0
fi

require_newer_version cloudflared "$current_version" "$latest_version"

echo "Updating cloudflared from $current_version to $latest_version"
source_url="https://github.com/cloudflare/cloudflared/archive/refs/tags/${latest_version}.tar.gz"
source_hash=$(prefetch_hash "$source_url" unpack)

build_log=$(mktemp)
cleanup() {
  rm -f "$build_log"
}
trap cleanup EXIT

candidate_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$source_hash" \
  --arg vendorHash "$dummy_sha256" \
  '{ version: $version, hash: $hash, vendorHash: $vendorHash }')

if build_candidate \
  "$repository_root" \
  "$package_file" \
  "$candidate_data" >"$build_log" 2>&1; then
  echo "The dummy vendorHash unexpectedly succeeded" >&2
  exit 1
fi

vendor_hash=$(hash_from_build_log "$build_log" "vendorHash")

version_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg hash "$source_hash" \
  --arg vendorHash "$vendor_hash" \
  '{ version: $version, hash: $hash, vendorHash: $vendorHash }')

build_candidate "$repository_root" "$package_file" "$version_data"
write_json_data "$hashes_file" "$version_data"
echo "Updated cloudflared to $latest_version"
