#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

script_directory=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repository_root=$(git -C "$script_directory" rev-parse --show-toplevel)
# shellcheck source=../../../../scripts/update-lib.sh
source "$repository_root/scripts/update-lib.sh"

readonly hashes_file="$script_directory/hashes.json"
readonly release_api="https://api.github.com/repos/27Aaron/Mimotion/releases/latest"
readonly package_file="pkgs/by-name/mi/mimotion/package.nix"

readonly systems=(
  "aarch64-darwin:aarch64-apple-darwin"
  "aarch64-linux:aarch64-unknown-linux-musl"
  "x86_64-linux:x86_64-unknown-linux-musl"
)

release=$(github_api "$release_api")
latest_version=$(jq --exit-status --raw-output '
  select(.draft == false and .prerelease == false)
  | .tag_name
  | capture("^v(?<version>[0-9]+\\.[0-9]+\\.[0-9]+)$").version
' <<<"$release")
current_version=$(jq --exit-status --raw-output .version "$hashes_file")

if [[ $current_version == "$latest_version" ]]; then
  echo "mimotion is already up to date ($current_version)"
  exit 0
fi

require_newer_version mimotion "$current_version" "$latest_version"

echo "Updating mimotion from $current_version to $latest_version"

# Verify checksums.txt against GitHub's per-asset digests so a stale or
# mismatched checksum file fails here rather than at build time.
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
echo "Updated mimotion to $latest_version"
