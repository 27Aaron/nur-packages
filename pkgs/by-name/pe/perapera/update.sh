#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

readonly hashes_file="$script_directory/hashes.json"
readonly release_api="https://api.github.com/repos/27Aaron/PeraPera/releases/latest"
readonly package_file="pkgs/by-name/pe/perapera/package.nix"

readonly systems=(
  "aarch64-darwin:darwin-arm64"
  "aarch64-linux:linux-arm64"
  "x86_64-linux:linux-amd64"
)

release=$(github_api "$release_api")
latest_version=$(jq --exit-status --raw-output '
  select(.draft == false and .prerelease == false)
  | .tag_name
  | capture("^v(?<version>[0-9]+\\.[0-9]+\\.[0-9]+)$").version
' <<<"$release")
current_version=$(jq --exit-status --raw-output .version "$hashes_file")

if [[ $current_version == "$latest_version" ]]; then
  echo "perapera is already up to date ($current_version)"
  exit 0
fi

require_newer_version perapera "$current_version" "$latest_version"

echo "Updating perapera from $current_version to $latest_version"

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
  | while IFS=$'\t' read -r system hex; do
      printf '%s\t%s\n' "$system" "$(nix hash convert --hash-algo sha256 --to sri "$hex")"
    done \
  | jq --exit-status --raw-input --slurp '
      split("\n")
      | map(select(length > 0))
      | map(split("\t") | {key: .[0], value: .[1]})
      | from_entries')

version_data=$(jq --exit-status --null-input \
  --arg version "$latest_version" \
  --argjson hashes "$hashes" \
  '{ version: $version, hashes: $hashes }')

build_candidate "$repository_root" "$package_file" "$version_data"
write_json_data "$hashes_file" "$version_data"
echo "Updated perapera to $latest_version"
