#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

if (($# < 1 || $# > 2)); then
  echo "Usage: $0 <changed-files-list> [failed-updates-list]" >&2
  exit 2
fi

readonly changed_files_list=$1
readonly failures_file=${2:-}

entries=$(mktemp)
cleanup() {
  rm -f "$entries"
}
trap cleanup EXIT

while IFS= read -r changed_file; do
  if [[ $changed_file =~ ^pkgs/by-name/[^/]+/[^/]+/hashes\.json$ ]]; then
    package=$(basename "$(dirname "$changed_file")")
    old_version=$(git show "HEAD:$changed_file" | jq --exit-status --raw-output .version)
    new_version=$(jq --exit-status --raw-output .version "$changed_file")
    printf '%s\t%s\t%s\n' "$package" "$old_version" "$new_version"
  fi
done <"$changed_files_list" | sort >"$entries"

changelogs='{}'
if [[ -s $entries ]]; then
  NUR_PACKAGES=$(
    cut -f1 "$entries" \
      | jq --raw-input --slurp --compact-output 'split("\n") | map(select(length > 0))'
  )
  # Nix string interpolation inside single quotes.
  # shellcheck disable=SC2016
  changelogs=$(
    NUR_PACKAGES=$NUR_PACKAGES nix eval --impure --json --no-write-lock-file --expr '
      let
        repo = builtins.getFlake ("path:" + toString ./.);
        names = builtins.fromJSON (builtins.getEnv "NUR_PACKAGES");
        systems = builtins.attrNames repo.packages;
        changelog =
          name:
          let
            available = builtins.filter (system: repo.packages.${system} ? ${name}) systems;
          in
          if available == [ ] then
            ""
          else
            repo.packages.${builtins.head available}.${name}.meta.changelog or "";
      in
      builtins.listToAttrs (
        map (name: {
          inherit name;
          value = changelog name;
        }) names
      )
    '
  )
fi

titles=()
urls=()
while IFS=$'\t' read -r package old_version new_version; do
  url=$(jq --raw-output --arg name "$package" '.[$name] // ""' <<<"$changelogs")
  titles+=("$package: $old_version -> $new_version")
  urls+=("$url")
done <"$entries"

if grep --quiet --line-regexp --fixed-strings flake.lock "$changed_files_list"; then
  old_rev=$(git show HEAD:flake.lock | jq --exit-status --raw-output '.nodes.nixpkgs.locked.rev')
  new_rev=$(jq --exit-status --raw-output '.nodes.nixpkgs.locked.rev' flake.lock)
  titles+=("nixpkgs: ${old_rev:0:8} -> ${new_rev:0:8}")
  urls+=("https://github.com/NixOS/nixpkgs/compare/${old_rev}...${new_rev}")
fi

if ((${#titles[@]} == 0)); then
  title="docs(readme): refresh package index"
  body="Regenerate the package index from evaluated flake metadata."
elif ((${#titles[@]} == 1)); then
  title="${titles[0]}"
  body="${urls[0]}"
else
  title=$(printf '%s, ' "${titles[@]}")
  title=${title%, }
  # GitHub caps PR titles at 256 chars; leave room for the squash PR number.
  if ((${#title} > 240)); then
    title="${titles[0]} (+$((${#titles[@]} - 1)))"
  fi
  body=""
  for ((i = 0; i < ${#titles[@]}; i++)); do
    if ((i > 0)); then
      body+=$'\n\n'
    fi
    body+="${titles[i]}"
    if [[ -n ${urls[i]} ]]; then
      body+=$'\n'"${urls[i]}"
    fi
  done
fi

if [[ -n $failures_file && -s $failures_file ]]; then
  if [[ -n $body ]]; then
    body+=$'\n\n'
  fi
  body+="Failed updaters, left unchanged:"$'\n'
  body+=$(sed 's/^/- /' "$failures_file")
fi

if [[ -n $body ]]; then
  message="${title}"$'\n\n'"${body}"
else
  message="$title"
fi

write_output() {
  local key=$1
  local value=$2
  local delimiter="UPDATE_${key}_EOF"

  printf '%s<<%s\n%s\n%s\n' "$key" "$delimiter" "$value" "$delimiter"
}

if [[ -n ${GITHUB_OUTPUT:-} ]]; then
  {
    write_output title "$title"
    write_output body "$body"
    write_output message "$message"
  } >>"$GITHUB_OUTPUT"
else
  printf '%s\n' "$message"
fi
