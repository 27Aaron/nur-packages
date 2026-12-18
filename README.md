<div align="center">
  <img src="https://img.shields.io/badge/Aaron%27s%20NUR%20Packages-5277C3.svg?style=for-the-badge&logo=nixos&logoColor=white" height="28" alt="Aaron's NUR Packages">
</div>

<p align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" width="400" alt="Catppuccin Macchiato palette">
</p>

<p align="center">
  <a href="https://github.com/27Aaron/nur-packages/actions/workflows/ci.yml"><img alt="CI" src="https://img.shields.io/github/actions/workflow/status/27Aaron/nur-packages/ci.yml?branch=main&style=for-the-badge&logo=githubactions&label=CI&color=A6DA95&logoColor=D9E0EE&labelColor=302D41"></a>
  <a href="https://aaron.cachix.org"><img alt="Cachix" src="https://img.shields.io/badge/cachix-aaron-8AADF4?style=for-the-badge&logo=nixos&logoColor=D9E0EE&labelColor=302D41"></a>
  <a href="https://github.com/27Aaron/nur-packages/stargazers"><img alt="Stargazers" src="https://img.shields.io/github/stars/27Aaron/nur-packages?style=for-the-badge&logo=starship&color=C9CBFF&logoColor=D9E0EE&labelColor=302D41"></a>
  <a href="https://github.com/27Aaron/nur-packages/commits/main"><img alt="Commit activity" src="https://img.shields.io/github/commit-activity/y/27Aaron/nur-packages?style=for-the-badge&logo=upptime&color=B5E8E0&logoColor=D9E0EE&labelColor=302D41"></a>
</p>

## Packages

<!--START_SECTION:packages-->

| Package | Version | Description | License |
| --- | --- | --- | --- |
| [**bilihud**](./pkgs/by-name/bi/bilihud/package.nix) | [`0.7.2`](https://github.com/locez/bilihud/releases/tag/v0.7.2) | Bilibili live-stream danmaku overlay for fullscreen games | MIT |
| [**cloudflared**](./pkgs/by-name/cl/cloudflared/package.nix) | [`2026.12.2`](https://github.com/cloudflare/cloudflared/releases/tag/2026.12.2) | Client for Cloudflare Tunnel, Access, and DNS over HTTPS | Apache-2.0 |
| [**geolite2**](./pkgs/by-name/ge/geolite2/package.nix) | [`2026.12.16`](https://github.com/P3TERX/GeoLite.mmdb/releases/tag/2026.12.16) | MaxMind GeoLite2 ASN, City, and Country databases | CC-BY-SA-4.0 |
| [**kotonoha**](./pkgs/by-name/ko/kotonoha/package.nix) | [`0.4.1`](https://github.com/locez/kotonoha/releases/tag/v0.4.1) | Linux desktop lyrics overlay for MPRIS players | LGPL-2.1-or-later, MIT |
| [**merry**](./pkgs/by-name/me/merry/package.nix) | [`0.1.6`](https://github.com/locez/merry/releases/tag/v0.1.6) | Lightweight terminal coding agent powered by a unified Rust runtime | MIT, Apache-2.0 |
| [**mimotion**](./pkgs/by-name/mi/mimotion/package.nix) | [`4.1.0`](https://github.com/27Aaron/Mimotion/releases/tag/v4.1.0) | Self-hosted Xiaomi/Zepp auto step counter service | GPL-3.0-only |
| [**perapera**](./pkgs/by-name/pe/perapera/package.nix) | [`0.6.1`](https://github.com/27Aaron/PeraPera/releases/tag/v0.6.1) | Self-hosted reading management platform | GPL-3.0-only |

<!--END_SECTION:packages-->

## Usage

Run directly:

```console
nix run github:27Aaron/nur-packages#perapera
```

### Flakes

Add as a flake input and enable the overlay in NixOS or `nix-darwin`:

```nix
# flake.nix
{
  inputs.nur-packages.url = "github:27Aaron/nur-packages";
}
```

```nix
# NixOS / nix-darwin module
{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [ inputs.nur-packages.overlays.default ];
  environment.systemPackages = [ pkgs.perapera ];
}
```

### Binary cache

CI pushes `x86_64-linux` builds to [aaron.cachix.org](https://aaron.cachix.org). Flakes configure it via `nixConfig` when prompted, or add it once system-wide:

```nix
{
  nix.settings.substituters = [ "https://aaron.cachix.org" ];
  nix.settings.trusted-public-keys = [ "aaron.cachix.org-1:Dgj1ynqMRfw7ou/sfTxD9ycWyMtmNDK9wgDZZNJ8xRc=" ];
}
```

<details>
<summary>Other usage (without overlay &amp; without flakes)</summary>

**Without overlay**:

```nix
{ inputs, pkgs, ... }:
{
  environment.systemPackages = [
    inputs.nur-packages.packages.${pkgs.stdenv.hostPlatform.system}.perapera
  ];
}
```

**Without flakes**:

```nix
let
  pkgs = import <nixpkgs> { };
  nur = import (builtins.fetchTarball "https://github.com/27Aaron/nur-packages/archive/main.tar.gz") {
    inherit pkgs;
  };
in
nur.perapera
```

</details>

<details>
<summary>Development</summary>

Packages live under `pkgs/by-name/<prefix>/<name>/package.nix` and are discovered automatically alongside `apps/`, `lib/`, and `overlays/`.

| Command | Purpose |
| --- | --- |
| `just check` / `./scripts/check.sh` | Run formatting, flake checks, README check, linting, and NUR selectors |
| `just fmt` / `nix fmt` | Format Nix files |
| `just readme` / `nix run .#update-readme` | Regenerate the package table |
| `just update [pkg ...]` / `nix run .#update-sources` | Update versions, hashes, and the README table |

</details>

## Thanks

- [Lantian's NUR](https://github.com/xddxdd/nur-packages)
