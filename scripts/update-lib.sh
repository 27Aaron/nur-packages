set -o errexit
set -o nounset
set -o pipefail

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
  local repository_root=$1
  local package_path=$2
  local version_data=$3

  NUR_REPOSITORY_ROOT=$repository_root \
    NUR_PACKAGE_PATH=$package_path \
    NUR_UPDATE_DATA=$version_data \
    nix build --impure --no-link --no-write-lock-file --expr "$candidate_expression"
}

write_json_data() {
  local file=$1
  local data=$2
  local temporary

  temporary=$(mktemp "${file}.tmp.XXXXXX")
  if jq . <<<"$data" >"$temporary"; then
    :
  else
    local status=$?
    rm -f "$temporary"
    return "$status"
  fi

  if chmod 0644 "$temporary"; then
    :
  else
    local status=$?
    rm -f "$temporary"
    return "$status"
  fi

  if mv "$temporary" "$file"; then
    :
  else
    local status=$?
    rm -f "$temporary"
    return "$status"
  fi
}

# Dotted numeric versions only: 1.2.10 compares greater than 1.2.9. Pre-release
# versions need their own comparison; dsh-desktop keeps one.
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

# Stop a run that would replace the pinned version with an older one. Equal
# versions are not a downgrade; callers skip those before asking.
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

# The hash Nix reports after a build that was given dummy_sha256. The mismatch
# is printed as "specified: <dummy>" followed later by "got: <real>", and the
# first such pair is the one this build was asked to discover. Later mismatches
# belong to dependencies and must not be picked up.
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
