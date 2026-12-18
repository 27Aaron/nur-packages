{
  description = "Aaron's personal Nix package repository";

  nixConfig = {
    extra-substituters = [ "https://aaron.cachix.org" ];
    extra-trusted-public-keys = [ "aaron.cachix.org-1:Dgj1ynqMRfw7ou/sfTxD9ycWyMtmNDK9wgDZZNJ8xRc=" ];
  };

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  outputs =
    {
      self,
      nixpkgs,
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = lib.genAttrs systems;
      pkgsFor = forAllSystems (
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        }
      );
      repositorySource = builtins.path {
        name = "nur-packages-source";
        path = ./.;
        filter =
          path: _type:
          let
            name = builtins.baseNameOf path;
          in
          name != ".git" && name != "result" && !lib.hasPrefix "result-" name;
      };
      checksFor =
        system:
        let
          packageChecks = self.packages.${system};
          repositoryChecks = import ./checks {
            pkgs = pkgsFor.${system};
            apps = self.apps.${system};
            repositoryRoot = repositorySource;
          };
          collisions = builtins.attrNames (builtins.intersectAttrs packageChecks repositoryChecks);
        in
        if collisions != [ ] then
          throw "Packages collide with repository checks: ${lib.concatStringsSep ", " collisions}"
        else
          packageChecks // repositoryChecks;
    in
    {
      legacyPackages = forAllSystems (
        system:
        import ./default.nix {
          pkgs = pkgsFor.${system};
        }
      );
      packages = forAllSystems (
        system:
        let
          pkgs = pkgsFor.${system};
        in
        lib.filterAttrs (
          _name: package: lib.isDerivation package && lib.meta.availableOn pkgs.stdenv.hostPlatform package
        ) self.legacyPackages.${system}
      );
      checks = forAllSystems checksFor;
      formatter = forAllSystems (system: pkgsFor.${system}.nixfmt-tree);
      apps = forAllSystems (
        system:
        import ./apps {
          pkgs = pkgsFor.${system};
        }
      );
      lib = import ./lib { inherit lib; };
      overlays = import ./overlays;
    };
}
