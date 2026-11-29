<div align="center">
  <img src="https://img.shields.io/badge/Aaron%27s%20NUR%20Packages-5277C3.svg?style=for-the-badge&logo=nixos&logoColor=white" height="28" alt="Aaron's NUR Packages">
</div>

<p align="center">
  <img src="https://raw.githubusercontent.com/catppuccin/catppuccin/main/assets/palette/macchiato.png" width="400" alt="Catppuccin Macchiato palette">
</p>

<p align="center">
  <a href="https://github.com/27Aaron/nur-packages/stargazers"><img alt="Stargazers" src="https://img.shields.io/github/stars/27Aaron/nur-packages?style=for-the-badge&logo=starship&color=C9CBFF&logoColor=D9E0EE&labelColor=302D41"></a>
  <a href="https://github.com/27Aaron/nur-packages/forks"><img alt="Forks" src="https://img.shields.io/github/forks/27Aaron/nur-packages?style=for-the-badge&logo=forgejo&color=F2CDCD&logoColor=D9E0EE&labelColor=302D41"></a>
  <a href="https://github.com/27Aaron/nur-packages/commits/"><img alt="Commit activity" src="https://img.shields.io/github/commit-activity/y/27Aaron/nur-packages?style=for-the-badge&logo=upptime&color=B5E8E0&logoColor=D9E0EE&labelColor=302D41"></a>
</p>

Supported systems are `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`.

`x86_64-linux` builds from CI are published to the public cache [`aaron`](https://aaron.cachix.org). The flake's `nixConfig` points Nix at this cache; accept that configuration when prompted. The same cache can be added system-wide with `cachix use aaron`.

Darwin and `aarch64-linux` outputs are not built in CI and are absent from this cache.

## Packages

<!--START_SECTION:packages-->

<details>
<summary>Package set: (Uncategorized) (6 packages)</summary>

| Name | Path | Version | Description |
| --- | --- | --- | --- |
| [bilihud](https://github.com/locez/bilihud) | [`bilihud`](./pkgs/by-name/bi/bilihud) | 0.7.2 | Bilibili live-stream danmaku overlay for fullscreen games |
| [cloudflared](https://github.com/cloudflare/cloudflared) | [`cloudflared`](./pkgs/by-name/cl/cloudflared) | 2026.11.2 | Client for Cloudflare Tunnel, Access, and DNS over HTTPS |
| [dsh-desktop](https://github.com/deepseek-ai/deepseek-harness) | [`dsh-desktop`](./pkgs/by-name/ds/dsh-desktop) | 0.2.3-alpha.3 | Electron desktop shell for DeepSeek Harness |
| [geolite2](https://github.com/P3TERX/GeoLite.mmdb) | [`geolite2`](./pkgs/by-name/ge/geolite2) | 2026.11.28 | MaxMind GeoLite2 ASN, City, and Country databases |
| [kotonoha](https://github.com/locez/kotonoha) | [`kotonoha`](./pkgs/by-name/ko/kotonoha) | 0.3.2 | Linux desktop lyrics overlay for MPRIS players |
| [weread-kit](https://github.com/27Aaron/WeRead-Kit) | [`weread-kit`](./pkgs/by-name/we/weread-kit) | 0.5.4 | WeRead account management and reading challenge automation |

</details>
<!--END_SECTION:packages-->

## Thanks

- [Lantian's NUR](https://github.com/xddxdd/nur-packages)
