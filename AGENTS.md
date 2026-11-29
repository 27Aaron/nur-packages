# Repository Agent Guide

## Scope and Communication

This file applies to the entire repository.

- Keep communication concise. Do not send optional commentary.
- Inspect both staged and unstaged changes before editing or committing.
- Preserve unrelated user changes and never rewrite history or push unless asked.

## Repository Purpose

This is a personal Nix User Repository (NUR) built against nixpkgs unstable.
Its public interfaces are both the flake outputs in `flake.nix` and the classic
NUR entry points in `default.nix`, `overlay.nix`, and `ci.nix`.

Supported systems are:

- `aarch64-darwin`
- `aarch64-linux`
- `x86_64-linux`

Keep these interfaces compatible when reorganizing internal files. A flake-only
implementation is not sufficient if it breaks NUR evaluation.

## Automatic Discovery

Repository contents are discovered rather than registered by hand.

- Packages live at `pkgs/by-name/<prefix>/<name>/package.nix`. Follow the
  existing two-character prefix convention. Do not add package entries to
  `default.nix` manually.
- `lib/name.nix` or `lib/name/default.nix` accepts `{ lib }` and returns an
  attribute set. Library sets are merged recursively; duplicate leaf attributes
  are errors.
- `apps/name.nix` or `apps/name/default.nix` accepts `{ pkgs }` and returns a
  flake app definition.
- `overlays/name.nix` or `overlays/name/default.nix` evaluates to an overlay.
  The name `default` is reserved for `overlay.nix`.
- A directory's own `default.nix` is its aggregator and is never exported as a
  discovered attribute.

Do not create both `name.nix` and `name/default.nix`; discovery rejects the
duplicate. Matching file and directory symlinks are supported. The explicit
`readFile` forcing in `support/discover.nix` is intentional: on Lix,
`pathExists` and `readFileType` do not reliably identify a dangling file
symlink. Do not simplify that check without equivalent fixture coverage.

Packages must not use the reserved root names `lib` or `overlays`.

`support/reserved-names.nix` must remain exactly synchronized with the special
outputs assembled in `default.nix`. Cross-prefix package collisions and all
reserved-name collisions must fail instead of using last-write-wins merging.

## Overlay Invariant

`overlay.nix` must build the repository with `prev`, not `final`. Importing
`default.nix` with `final` reaches `final.lib` while the overlay fixed point is
still being constructed and causes infinite recursion. Supporting packages that
depend on sibling repository packages would require a separate bootstrap design;
do not make a mechanical `prev` to `final` replacement.

## Flake and CI Semantics

- `legacyPackages` contains packages plus the special NUR namespaces.
- `packages` contains only derivations supported on the selected system.
- `checks` contains every package supported on that system plus repository
  invariant, formatting, shell, and updater checks, so `nix flake check`
  performs real build smoke tests.
- `ci.nix` is a separate NUR build/cache selector. It filters broken and
  non-free packages from builds and honors `preferLocalBuild` for caching.
  `cachePaths` also includes package-provided fixed-output paths that must be
  retained independently from runtime closures.
  Do not apply the cache policy to local flake checks without a concrete need.
- GitHub Actions pulls from and pushes to the public Cachix cache `aaron`
  with `CACHIX_AUTH_TOKEN`. Signing stays managed by Cachix; do not add a signing
  key. Fork pull requests only pull. The cache receives `x86_64-linux` builds
  only, because that is the CI runner.
- CI calls `scripts/check.sh --current-system` and therefore only evaluates and
  builds `x86_64-linux`. Do not add `aarch64-linux` or `aarch64-darwin` runners.
  A local `./scripts/check.sh` still evaluates every supported system.
- `apps`, the formatter, packages, and checks must remain available for every
  supported system.
- Pull-request labels and workflow-facing metadata are written in English.
- The `pull_request_target` metadata workflow must never check out or execute
  pull-request-controlled code; its write permissions are only for assignment
  and labels.
- Pull-request README generation is deliberately split across trust boundaries.
  The `pull_request` workflow may evaluate pull-request code but stays read-only.
  The `workflow_run` publisher must never execute pull-request code and may only
  copy a validated `README.md` artifact into the current same-repository head.
- The README publisher requires `UPDATE_PR_TOKEN` and must not fall back to
  `GITHUB_TOKEN`: its commit needs to trigger the normal pull-request workflows.
- `.github/workflows/auto-merge.yml` squash-merges a passing pull request when
  its author is `27Aaron`, `3ayonara`, or `dependabot[bot]` and the head
  repository is this one. It runs from the default branch on `workflow_run`,
  must not check out pull-request code, and must use `UPDATE_PR_TOKEN` rather
  than `GITHUB_TOKEN`. Leave `automation/update-sources` to the updater's own
  merge job so a failed updater is not merged.

## Package Sources and Updates

Mutable versions and hashes live in a `hashes.json` beside each package. Package
expressions read that file through an overridable `versionData` argument, which
lets update programs build a candidate without first changing the working tree.
The package table in `README.md` is generated between its section markers from
the union of discovered package outputs on all supported systems. Metadata for
a package must match everywhere that package is available.

- Prefer `nix run .#update-sources` from the repository root over hand-editing
  package hashes.
- Package-specific update programs must be named `update.*`, live below
  `pkgs/by-name`, and be executable in Git.
- Ordinary source updates should modify only the package's `hashes.json` and the
  generated package table in `README.md`.
- Updaters must calculate and fully build candidate data before atomically
  replacing `hashes.json`; failures must leave the tracked file unchanged.
- `scripts/update-readme.sh --check` must fail when package discovery or metadata
  no longer matches the generated README table.
- `UPDATE_PR_TOKEN` should be configured when automated update pull requests
  need to trigger the normal pull-request workflow without manual approval.
- Short-lived upstream assets must be mirrored permanently or exposed through
  a package `cachePaths` list and retained in the binary cache.

`scripts/update-sources.sh` must remain strict and fail-fast. Preserve all of
these properties when editing it:

- `errexit`, `nounset`, and `pipefail` are enabled.
- File enumeration is deterministic and NUL-delimited.
- Ripgrep exit code `1` means no files; exit codes greater than `1` are errors
  and must propagate.
- Failures from file enumeration are fatal and abort the run immediately.
- A failing package update script is failure-isolated: the remaining updaters
  still run, the failed package is left unchanged, all failures are reported at
  the end, the overall exit status is non-zero, and the optional
  `NUR_UPDATE_FAILURES_FILE` receives the failed package names so CI can
  publish partial updates with the failures listed in the pull request.

Running the update app may update package versions and dependency hashes.
Do not use it as a casual smoke test in the main working tree; use a temporary
checkout when an end-to-end update test is required.

## Validation

`scripts/check.sh` is the single validation entry point and the same suite CI
runs. It covers formatting, evaluation on every supported system, a real
`nix flake check` build pass, the generated README table, expected discovery
evaluation failures, updater coverage, shell syntax, the classic NUR
selectors, and whitespace checks. Run checks in proportion to the change; for
repository-wide or shared discovery changes, use the full suite:

```console
./scripts/check.sh
```

Use `./scripts/check.sh --no-build` when the affected packages were already
built and only the evaluation-level suite is needed.

Do not add `--strict` to those derivation-list commands with the current
Lix toolchain: it can terminate the evaluator with status 139 while printing
large derivation values. Use `nix eval` with a small projection when strict JSON
validation is needed.

On an Apple Silicon host, the normal flake check builds the Darwin checks. The
all-systems no-build command only evaluates and instantiates the Linux outputs;
do not report that as an actual `aarch64-linux` or `x86_64-linux` build. CI does
not run that all-systems pass.

The classic NUR selectors in `ci.nix` are instantiated together, once, by
counting `buildOutputs`, `cacheOutputs`, and `cachePaths`. Do not split them
back into three evaluations, and do not print the derivation lists.

When changing `support/discover.nix`, add or run focused fixtures for regular
files, `name/default.nix` directories, both symlink shapes, broken file symlinks,
duplicate names, and reserved names. When changing library merging, cover both
successful nested merges and duplicate nested leaves.

## Documentation and Commits

- Update `README.md` when public outputs, supported systems, discovery rules, or
  maintenance commands change.
- Use focused Conventional Commits matching the existing history.
- Keep `hashes.json` source updates in a separate `build(sources): ...` commit.
- Stage, commit, or push only when explicitly requested.
