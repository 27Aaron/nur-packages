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

```nix
{
  inputs.nur-packages.url = "github:27Aaron/nur-packages";

  # In a NixOS or nix-darwin module:
  environment.systemPackages = with inputs.nur-packages.packages.${pkgs.stdenv.hostPlatform.system}; [
    cloudflared
  ];
}
```

<!--START_SECTION:packages-->

<details>
<summary><strong><a href="https://github.com/locez/bilihud">bilihud</a></strong> - Bilibili live-stream danmaku overlay for fullscreen games</summary>

- **License**: MIT
- **Homepage**: https://github.com/locez/bilihud
- **Usage**: `nix run github:27Aaron/nur-packages#bilihud`
- **Nix**: [package.nix](./pkgs/by-name/bi/bilihud/package.nix)

</details>
<details>
<summary><strong><a href="https://github.com/cloudflare/cloudflared">cloudflared</a></strong> - Client for Cloudflare Tunnel, Access, and DNS over HTTPS</summary>

- **License**: Apache-2.0
- **Homepage**: https://github.com/cloudflare/cloudflared
- **Usage**: `nix run github:27Aaron/nur-packages#cloudflared`
- **Nix**: [package.nix](./pkgs/by-name/cl/cloudflared/package.nix)

</details>
<details>
<summary><strong><a href="https://github.com/deepseek-ai/deepseek-harness">dsh-desktop</a></strong> - Electron desktop shell for DeepSeek Harness</summary>

- **License**: MIT
- **Homepage**: https://github.com/deepseek-ai/deepseek-harness
- **Usage**: `nix run github:27Aaron/nur-packages#dsh-desktop`
- **Documentation**: [README.md](./pkgs/by-name/ds/dsh-desktop/README.md)
- **Platforms**: Linux
- **Nix**: [package.nix](./pkgs/by-name/ds/dsh-desktop/package.nix)

</details>
<details>
<summary><strong><a href="https://github.com/P3TERX/GeoLite.mmdb">geolite2</a></strong> - MaxMind GeoLite2 ASN, City, and Country databases</summary>

- **License**: CC-BY-SA-4.0
- **Homepage**: https://github.com/P3TERX/GeoLite.mmdb
- **Nix**: [package.nix](./pkgs/by-name/ge/geolite2/package.nix)

</details>
<details>
<summary><strong><a href="https://github.com/locez/kotonoha">kotonoha</a></strong> - Linux desktop lyrics overlay for MPRIS players</summary>

- **License**: LGPL-2.1-or-later, MIT
- **Homepage**: https://github.com/locez/kotonoha
- **Usage**: `nix run github:27Aaron/nur-packages#kotonoha`
- **Platforms**: Linux
- **Nix**: [package.nix](./pkgs/by-name/ko/kotonoha/package.nix)

</details>
<details>
<summary><strong><a href="https://github.com/27Aaron/WeRead-Kit">weread-kit</a></strong> - WeRead account management and reading challenge automation</summary>

- **License**: MIT
- **Homepage**: https://github.com/27Aaron/WeRead-Kit
- **Usage**: `nix run github:27Aaron/nur-packages#weread-kit`
- **Nix**: [package.nix](./pkgs/by-name/we/weread-kit/package.nix)

</details>
<!--END_SECTION:packages-->

## Thanks

- [Lantian's NUR](https://github.com/xddxdd/nur-packages)
