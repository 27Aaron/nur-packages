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

## Binary cache

The flake already points Nix at the cache through `nixConfig`. Accept that configuration when prompted, or add it once for the whole system:

```nix
{
  nix.settings.substituters = [ "https://aaron.cachix.org" ];
  nix.settings.trusted-public-keys = [ "aaron.cachix.org-1:Dgj1ynqMRfw7ou/sfTxD9ycWyMtmNDK9wgDZZNJ8xRc=" ];
}
```

## Packages

<!--START_SECTION:packages-->

| Name | Path | Platforms | Version | Description |
| --- | --- | --- | --- | --- |
| [bilihud](https://github.com/locez/bilihud) | [`bilihud`](./pkgs/by-name/bi/bilihud) | Darwin, Linux | 0.7.2 | Bilibili live-stream danmaku overlay for fullscreen games |
| [cloudflared](https://github.com/cloudflare/cloudflared) | [`cloudflared`](./pkgs/by-name/cl/cloudflared) | Darwin, Linux | 2026.11.2 | Client for Cloudflare Tunnel, Access, and DNS over HTTPS |
| [dsh-desktop](https://github.com/deepseek-ai/deepseek-harness) | [`dsh-desktop`](./pkgs/by-name/ds/dsh-desktop) | Linux | 0.2.3-alpha.3 | Electron desktop shell for DeepSeek Harness |
| [geolite2](https://github.com/P3TERX/GeoLite.mmdb) | [`geolite2`](./pkgs/by-name/ge/geolite2) | Darwin, Linux | 2026.11.28 | MaxMind GeoLite2 ASN, City, and Country databases |
| [kotonoha](https://github.com/locez/kotonoha) | [`kotonoha`](./pkgs/by-name/ko/kotonoha) | Linux | 0.3.2 | Linux desktop lyrics overlay for MPRIS players |
| [weread-kit](https://github.com/27Aaron/WeRead-Kit) | [`weread-kit`](./pkgs/by-name/we/weread-kit) | Darwin, Linux | 0.5.4 | WeRead account management and reading challenge automation |
<!--END_SECTION:packages-->

## Thanks

- [Lantian's NUR](https://github.com/xddxdd/nur-packages)
