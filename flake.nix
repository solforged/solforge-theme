{
  description = "Solforge and Orrery themes and the Solforge desktop shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system: rec {
        solforge-shell = nixpkgs.legacyPackages.${system}.callPackage ./shell/package.nix { };
        default = solforge-shell;
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.python3
            pkgs.ruff
            pkgs.shellcheck
            pkgs.ty
            pkgs.librsvg
            pkgs.imagemagick
          ];

          env = {
            FONTCONFIG_FILE = pkgs.makeFontsConf {
              fontDirectories = [ pkgs.ioskeley-mono.term ];
            };
          };
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);

      checks = forAllSystems (pkgs: {
        formatting = pkgs.nixfmt-tree.check self;

        palettes =
          pkgs.runCommand "check-palettes"
            {
              nativeBuildInputs = [ pkgs.python3 ];
              PYTHONDONTWRITEBYTECODE = "1";
            }
            ''
              cd ${self}
              python3 generate.py --check
              touch "$out"
            '';

        lint =
          pkgs.runCommand "check-lint"
            {
              nativeBuildInputs = [
                pkgs.ruff
                pkgs.shellcheck
                pkgs.ty
              ];
            }
            ''
              cd ${self}
              ruff check --no-cache
              ty check
              shellcheck shell/*.sh
              touch "$out"
            '';
      });
    };
}
