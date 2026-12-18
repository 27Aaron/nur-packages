#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

readonly systems=(
  "aarch64-darwin:darwin-arm64"
  "aarch64-linux:linux-arm64"
  "x86_64-linux:linux-amd64"
)

release=$(github_latest_release "27Aaron/PeraPera")
latest_version=$(release_version "$release")
prepare_version_update "$latest_version"

hashes=$(jq --exit-status --null-input --raw-output \
  --argjson release "$release" '
    ($release.assets | map({key: .name, value: .digest}) | from_entries) as $digests
    | $ARGS.positional[]
    | split(":")
    | {system: .[0], asset: ("perapera-" + .[1])}
    | . as $item
    | if $digests | has($item.asset) then .
      else error("the release API lists no digest for \($item.asset)")
      end
    | ($digests[$item.asset] // "") as $digest
    | if ($digest | test("^sha256:[0-9a-f]{64}$")) then .
      else error("the release API has a malformed digest for \($item.asset)")
      end
    | "\($item.system)\t\($digest | sub("^sha256:"; ""))"
' \
  --args "${systems[@]}" \
  | hex_table_to_sri_json)

version_data=$(jq --exit-status --null-input \
  --arg version "$latest_version" \
  --argjson hashes "$hashes" \
  '{ version: $version, hashes: $hashes }')
finish_update "$version_data" "$latest_version"
