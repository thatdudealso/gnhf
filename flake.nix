{
  description = "gnhf: overnight coding agent loop that turns iterations into git commits";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs =
    {
      self,
      nixpkgs,
      systems,
    }:
    let
      inherit (nixpkgs) lib;
      eachSystem = lib.genAttrs (import systems);
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.unions [
          ./package.json
          ./pnpm-lock.yaml
          ./pnpm-workspace.yaml
          ./tsdown.config.ts
          ./tsconfig.json
          ./src
          ./skills
          ./LICENSE
          ./README.md
        ];
      };
    in
    {
      packages = eachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          gnhf = pkgs.callPackage ./nix/gnhf.nix { inherit src; };
        in
        {
          inherit gnhf;
          default = gnhf;
        }
      );

      apps = eachSystem (system: {
        default = {
          type = "app";
          program = lib.getExe self.packages.${system}.default;
        };
      });

      checks = eachSystem (system: {
        gnhf = self.packages.${system}.gnhf;
      });

      formatter = eachSystem (system: nixpkgs.legacyPackages.${system}.nixfmt-rfc-style);
    };
}
