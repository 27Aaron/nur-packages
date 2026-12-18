set shell := ["bash", "-euo", "pipefail", "-c"]

# Format the repository.
fmt:
    nix fmt

# Run the complete local validation suite.
check *args:
    ./scripts/check.sh {{ args }}

# Update package versions and hashes.
update *packages:
    nix run path:.#update-sources -- {{ packages }}

# Update the generated README package table.
readme:
    nix run path:.#update-readme
