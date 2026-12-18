set -o errexit
set -o nounset
set -o pipefail

readonly hashes_file="$script_directory/hashes.json"
readonly package_name="${script_directory##*/}"
readonly package_file="${script_directory#"$repository_root"/}/package.nix"

readonly dummy_sha256="sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="
readonly candidate_expression='
  let
    repository = builtins.getFlake ("path:" + builtins.getEnv "NUR_REPOSITORY_ROOT");
    system = builtins.currentSystem;
    pkgs = repository.inputs.nixpkgs.legacyPackages.${system};
    packagePath = repository.outPath + "/" + builtins.getEnv "NUR_PACKAGE_PATH";
    versionData = builtins.fromJSON (builtins.getEnv "NUR_UPDATE_DATA");
  in
  pkgs.callPackage packagePath { inherit versionData; }
'

github_api() {
  local url=$1
  local -a headers=(
    --header "Accept: application/vnd.github+json"
    --header "X-GitHub-Api-Version: 2022-11-28"
  )

  if [[ -n ${GITHUB_TOKEN:-} ]]; then
    headers+=(--header "Authorization: Bearer ${GITHUB_TOKEN}")
  fi

  curl --fail --silent --show-error --location "${headers[@]}" "$url"
}

github_latest_release() {
  local repo=$1
  github_api "https://api.github.com/repos/${repo}/releases/latest" \
    | jq --exit-status 'select(.draft == false and .prerelease == false)'
}

release_version() {
  local release=$1
  local pattern=${2:-'^v(?<version>[0-9]+\.[0-9]+\.[0-9]+)$'}

  jq --exit-status --raw-output --arg pattern "$pattern" \
    '.tag_name | capture($pattern).version' <<<"$release"
}

prefetch_hash() {
  local url=$1
  local mode=${2:-flat}
  local -a arguments=(store prefetch-file --json)

  if [[ $mode == unpack ]]; then
    arguments+=(--unpack)
  elif [[ $mode != flat ]]; then
    echo "Unknown prefetch mode: $mode" >&2
    return 2
  fi

  nix "${arguments[@]}" "$url" | jq --exit-status --raw-output .hash
}

build_candidate() {
  local version_data=$1

  NUR_REPOSITORY_ROOT=$repository_root \
    NUR_PACKAGE_PATH=$package_file \
    NUR_UPDATE_DATA=$version_data \
    nix build --impure --no-link --no-write-lock-file --expr "$candidate_expression"
}

write_json_data() {
  local file=$1
  local data=$2
  local temporary

  temporary=$(mktemp "${file}.tmp.XXXXXX")
  if jq . <<<"$data" >"$temporary" && chmod 0644 "$temporary" && mv "$temporary" "$file"; then
    return 0
  else
    local status=$?
    rm -f "$temporary"
    return "$status"
  fi
}

version_greater() {
  local left=$1
  local right=$2

  jq --exit-status --null-input \
    --arg left "$left" \
    --arg right "$right" '
      def parts: split(".") | map(tonumber);
      ($left | parts) > ($right | parts)
    ' >/dev/null
}

require_newer_version() {
  local name=$1
  local current=$2
  local latest=$3

  if version_greater "$latest" "$current"; then
    return 0
  fi

  echo "Refusing to downgrade $name from $current to $latest" >&2
  return 1
}

prepare_version_update() {
  local latest_version=$1
  local current_version

  current_version=$(jq --exit-status --raw-output '.version | strings | select(length > 0)' "$hashes_file")
  if [[ $current_version == "$latest_version" ]]; then
    echo "$package_name is already up to date ($current_version)"
    exit 0
  fi

  require_newer_version "$package_name" "$current_version" "$latest_version"
  echo "Updating $package_name from $current_version to $latest_version"
}

# Take only the first mismatch; later mismatches belong to dependencies.
hash_from_build_log() {
  local build_log=$1
  local what=$2
  local got

  if ! rg --fixed-strings --quiet "specified: $dummy_sha256" "$build_log"; then
    echo "The candidate build failed before checking the $what:" >&2
    tail -n 120 "$build_log" >&2
    return 1
  fi

  got=$(
    sed -n "/specified: $dummy_sha256/,/got:/ { s/^.*got:[[:space:]]*//p; }" "$build_log" \
      | head -n 1
  )
  if [[ ! $got =~ ^sha256-[A-Za-z0-9+/]{43}=$ ]]; then
    echo "Could not extract the $what from the failed build:" >&2
    tail -n 120 "$build_log" >&2
    return 1
  fi

  printf '%s\n' "$got"
}

discover_build_hash() {
  local candidate_data=$1
  local what=$2

  (
    local build_log
    build_log=$(mktemp)
    trap 'rm -f "$build_log"' EXIT

    if build_candidate "$candidate_data" >"$build_log" 2>&1; then
      echo "The dummy $what unexpectedly succeeded" >&2
      exit 1
    fi

    hash_from_build_log "$build_log" "$what"
  )
}

hex_table_to_sri_json() {
  while IFS=$'\t' read -r system hex; do
    printf '%s\t%s\n' "$system" "$(nix hash convert --hash-algo sha256 --to sri "$hex")"
  done \
    | jq --exit-status --raw-input --slurp '
        split("\n")
        | map(select(length > 0))
        | map(split("\t") | {key: .[0], value: .[1]})
        | from_entries'
}

github_release_sri_hashes() {
  local release=$1
  shift

  jq --exit-status --null-input --raw-output \
    --argjson release "$release" '
      ($release.assets | map({key: .name, value: .digest}) | from_entries) as $digests
      | $ARGS.positional[]
      | split(":")
      | {system: .[0], asset: .[1]}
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
    --args "$@" \
    | hex_table_to_sri_json
}

finish_update() {
  local version_data=$1
  local latest_version=$2

  build_candidate "$version_data"
  write_json_data "$hashes_file" "$version_data"
  echo "Updated $package_name to $latest_version"
}
