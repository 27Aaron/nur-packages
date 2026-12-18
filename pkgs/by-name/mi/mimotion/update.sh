#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

readonly systems=(
  "aarch64-darwin:aarch64-apple-darwin"
  "aarch64-linux:aarch64-unknown-linux-musl"
  "x86_64-linux:x86_64-unknown-linux-musl"
)

release=$(github_latest_release "27Aaron/Mimotion")
latest_version=$(release_version "$release")
prepare_version_update "$latest_version"

checksums=$(curl --fail --silent --show-error --location \
  "https://github.com/27Aaron/Mimotion/releases/download/v${latest_version}/checksums.txt")

hashes=$(jq --exit-status --null-input --raw-output \
  --arg version "$latest_version" \
  --argjson release "$release" \
  --arg checksums "$checksums" '
    ($release.assets | map({key: .name, value: .digest}) | from_entries) as $digests
    | ($checksums
      | split("\n")
      | map(select(length > 0))
      | map(split("  ") | {key: (.[1] | sub("^.*/"; "")), value: .[0]})
      | from_entries) as $sums
    | $ARGS.positional[]
    | split(":")
    | {system: .[0], asset: ("mimotion-v" + $version + "-" + .[1] + ".tar.gz")}
    | . as $item
    | if $sums | has($item.asset) then .
      else error("checksums.txt does not list \($item.asset)")
      end
    | if $digests | has($item.asset) then .
      else error("the release API lists no digest for \($item.asset)")
      end
    | if ($sums[$item.asset] | test("^[0-9a-f]{64}$")) then .
      else error("checksums.txt has a malformed entry for \($item.asset)")
      end
    | if $digests[$item.asset] == "sha256:" + $sums[$item.asset] then .
      else error("the API digest for \($item.asset) disagrees with checksums.txt")
      end
    | "\($item.system)\t\($sums[$item.asset])"
' \
  --args "${systems[@]}" \
  | hex_table_to_sri_json)

version_data=$(jq --exit-status --null-input \
  --arg version "$latest_version" \
  --argjson hashes "$hashes" \
  '{ version: $version, hashes: $hashes }')
finish_update "$version_data" "$latest_version"
