{
  description = "A formatter for the Kulala language";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    flake-parts.url = "github:hercules-ci/flake-parts";
    flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

    bun2nix-flake = {
      url = "github:nix-community/bun2nix";
      # TODO: this doesn't have the correct zig?
      # inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    bun2nix-flake,
    flake-parts,
    ...
  }:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin"];

      perSystem = {
        pkgs,
        system,
        ...
      }: let
        bun2nix = bun2nix-flake.packages.${system}.default;
        kulala-fmt = bun2nix.mkDerivation {
          packageJson = ./package.json;

          src = ./.;

          bunDeps = bun2nix.fetchBunDeps {
            bunNix = ./bun.nix;
          };

          nativeBuildInputs = with pkgs; [
            makeWrapper
          ];

          buildPhase = ''
            runHook preBuild

            bun run build

            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall

            install -Dm644 dist/cli.cjs $out/lib/kulala-fmt/kulala-fmt.js
            makeWrapper ${pkgs.lib.getExe pkgs.bun} $out/bin/kulala-fmt \
              --add-flags $out/lib/kulala-fmt/kulala-fmt.js

            runHook postInstall
          '';

          meta = {
            description = "A formatter for the Kulala language";
            license = pkgs.lib.licenses.mit;
            mainProgram = "kulala-fmt";
          };
        };
      in {
        packages = {
          default = kulala-fmt;
          kulala-fmt = kulala-fmt;
        };

        devShells.default = pkgs.mkShell {
          buildInputs = [
            pkgs.nodejs
            pkgs.bun
          ];

          shellHook = ''
            echo "Kulala formatter development environment"
            echo "Run 'bun install' to install dependencies"
            echo "Run 'bun run build' to build the project"
          '';
        };
      };
    };
}
