#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

release=$(github_latest_release "P3TERX/GeoLite.mmdb")
latest_version=$(release_version "$release" '^(?<version>[0-9]{4}\.[0-9]{2}\.[0-9]{2})$')
prepare_version_update "$latest_version"

asset_url() {
  local name=$1
  jq --exit-status --raw-output --arg name "$name" \
    '.assets[] | select(.name == $name) | .browser_download_url' <<<"$release"
}

asn_hash=$(prefetch_hash "$(asset_url GeoLite2-ASN.mmdb)")
city_hash=$(prefetch_hash "$(asset_url GeoLite2-City.mmdb)")
country_hash=$(prefetch_hash "$(asset_url GeoLite2-Country.mmdb)")

version_data=$(jq --null-input \
  --arg version "$latest_version" \
  --arg asn "$asn_hash" \
  --arg city "$city_hash" \
  --arg country "$country_hash" \
  '{ version: $version, hashes: { asn: $asn, city: $city, country: $country } }')
finish_update "$version_data" "$latest_version"
