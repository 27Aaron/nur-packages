#!/usr/bin/env bash

set -o errexit
set -o nounset
set -o pipefail

usage() {
  echo "Usage: $0 [--check]" >&2
}

check_mode=false
case $# in
  0) ;;
  1)
    if [[ $1 != "--check" ]]; then
      usage
      exit 2
    fi
    check_mode=true
    ;;
  *)
    usage
    exit 2
    ;;
esac

repository_root=$(git rev-parse --show-toplevel)
cd "$repository_root"

readonly readme="$repository_root/README.md"
readonly start_marker='<!--START_SECTION:packages-->'
readonly end_marker='<!--END_SECTION:packages-->'

start_count=0
end_count=0
while IFS= read -r line || [[ -n $line ]]; do
  if [[ $line == "$start_marker" ]]; then
    ((start_count += 1))
  elif [[ $line == "$end_marker" ]]; then
    ((end_count += 1))
  fi
done <"$readme"

if ((start_count != 1 || end_count != 1)); then
  echo "README.md must contain exactly one package section marker pair" >&2
  exit 1
fi

temporary_directory=$(mktemp -d)
new_readme=$(mktemp "$repository_root/.README.md.XXXXXX")
cleanup() {
  rm -rf "$temporary_directory"
  if [[ -n $new_readme ]]; then
    rm -f "$new_readme"
  fi
}
trap cleanup EXIT

readonly package_files="$temporary_directory/package-files"
readonly metadata_file="$temporary_directory/metadata.json"
readonly rows_file="$temporary_directory/rows"
readonly section_file="$temporary_directory/section"

file_status=0
rg --files --null --sort path -g 'package.nix' pkgs/by-name >"$package_files" || file_status=$?
if ((file_status != 0)); then
  if ((file_status == 1)); then
    echo "No packages found below pkgs/by-name" >&2
  fi
  exit "$file_status"
fi

# Nix string interpolation inside single quotes.
# shellcheck disable=SC2016
nix eval --impure --json --expr '
  let
    repository = builtins.getFlake ("path:" + toString ./.);
    inherit (repository.inputs.nixpkgs) lib;
    systems = builtins.attrNames repository.packages;
    licenseText =
      license:
      if builtins.isList license then
        lib.concatMapStringsSep ", " licenseText license
      else
        let
          spdxId = license.spdxId or "";
          shortName = license.shortName or "";
        in
        if spdxId != "" then spdxId else shortName;
    metadataFor =
      packages:
      builtins.mapAttrs (
        name: package:
        let
          homepage = package.meta.homepage or "";
          rawLicense = package.meta.license or null;
          license = if rawLicense == null then "" else licenseText rawLicense;
        in
        if rawLicense == null then
          throw "Package license is missing: ${name}"
        else if license == "" then
          throw "Package license has no SPDX id or short name: ${name}"
        else
          {
            description = package.meta.description or "";
            mainProgram = package.meta.mainProgram or "";
            inherit license;
            homepage =
              if builtins.isList homepage then
                if homepage == [ ] then "" else builtins.head homepage
              else
                homepage;
          }
      ) packages;
    mergeMetadata =
      result: metadata:
      lib.foldl'\'' (
        merged: name:
        let
          value = metadata.${name};
        in
        if builtins.hasAttr name merged then
          if merged.${name} == value then
            merged
          else
            throw "Package metadata differs between supported systems: ${name}"
        else
          merged // { ${name} = value; }
      ) result (builtins.attrNames metadata);
    merged = lib.foldl'\'' mergeMetadata { } (
      map (system: metadataFor repository.packages.${system}) systems
    );
    # Intersect with repository systems because meta.platforms can be wider (e.g. unix).
    canonical = builtins.mapAttrs (
      name: value:
      value
      // {
        platforms = builtins.filter (system: repository.packages.${system} ? ${name}) systems;
      }
    ) merged;
  in
  if systems == [ ] then
    throw "The flake exposes no package systems"
  else
    {
      inherit systems;
      packages = canonical;
    }
' >"$metadata_file"

package_entries=()
while IFS= read -r -d '' package_file; do
  package_directory=${package_file%/package.nix}
  package_name=${package_directory##*/}
  documentation=""
  if [[ -f $package_directory/README.md && ! -L $package_directory/README.md ]]; then
    documentation="$package_directory/README.md"
  fi
  package_entries+=("$package_name" "$package_directory" "$documentation")
done <"$package_files"

jq --exit-status --raw-output '
  def text:
    tostring
    | gsub("[\\r\\n\\t]+"; " ")
    | gsub("<"; "&lt;")
    | gsub(">"; "&gt;");

  def platform_note($all_systems):
    if . == $all_systems then ""
    elif . == ($all_systems | map(select(endswith("-linux")))) then "Linux"
    elif . == ($all_systems | map(select(endswith("-darwin")))) then "Darwin"
    else map(text) | join(", ")
    end;

  .systems as $systems
  | .packages as $packages
  | $ARGS.positional as $args
  | range(0; $args | length; 3)
  | {
      name: $args[.],
      path: $args[. + 1],
      documentation: $args[. + 2]
    }
  | . as $entry
  | $packages[$entry.name] as $package
  | if $package == null then
      error("Package output is missing: " + $entry.name)
    elif ($package.description // "") == "" then
      error("Package description is missing: " + $entry.name)
    elif ($package.homepage // "") == "" then
      error("Package homepage is missing: " + $entry.name)
    elif ($package.license // "") == "" then
      error("Package license is missing: " + $entry.name)
    elif ($package.platforms | type) != "array" or ($package.platforms | length) == 0 then
      error("Package platforms are missing: " + $entry.name)
    else
      ($package.platforms | platform_note($systems)) as $platform_note
      | "<details>\n"
      + "<summary><strong><a href=\"" + ($package.homepage | text) + "\">" + ($entry.name | text) + "</a></strong> - "
      + ($package.description | text) + "</summary>\n\n"
      + "- **License**: " + ($package.license | text) + "\n"
      + "- **Homepage**: " + ($package.homepage | text) + "\n"
      + (if ($package.mainProgram // "") == "" then ""
         else "- **Usage**: `nix run github:27Aaron/nur-packages#" + ($entry.name | text) + "`\n"
         end)
      + (if $entry.documentation == "" then ""
         else "- **Documentation**: [README.md](./" + $entry.documentation + ")\n"
         end)
      + (if $platform_note == "" then ""
         else "- **Platforms**: " + $platform_note + "\n"
         end)
      + "- **Nix**: [package.nix](./" + $entry.path + "/package.nix)\n"
      + "\n</details>"
    end
' "$metadata_file" --args "${package_entries[@]}" >"$rows_file"

{
  printf '\n'
  cat "$rows_file"
} >"$section_file"

inside_section=false
while IFS= read -r line || [[ -n $line ]]; do
  if [[ $line == "$start_marker" ]]; then
    if [[ $inside_section == true ]]; then
      echo "Nested README package section markers are not allowed" >&2
      exit 1
    fi
    printf '%s\n' "$line" >>"$new_readme"
    cat "$section_file" >>"$new_readme"
    inside_section=true
  elif [[ $line == "$end_marker" ]]; then
    if [[ $inside_section == false ]]; then
      echo "README package section markers are out of order" >&2
      exit 1
    fi
    inside_section=false
    printf '%s\n' "$line" >>"$new_readme"
  elif [[ $inside_section == false ]]; then
    printf '%s\n' "$line" >>"$new_readme"
  fi
done <"$readme"

if [[ $inside_section == true ]]; then
  echo "README package section is not closed" >&2
  exit 1
fi

chmod 0644 "$new_readme"

if cmp -s "$readme" "$new_readme"; then
  echo "README package table is up to date"
  exit 0
fi

if [[ $check_mode == true ]]; then
  echo "README package table is stale; run scripts/update-readme.sh" >&2
  exit 1
fi

mv "$new_readme" "$readme"
new_readme=""
echo "Updated README package table"
