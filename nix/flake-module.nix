{ lib, flake-parts-lib, ... }:
let
  inherit (flake-parts-lib) mkPerSystemOption;
  inherit (lib) types mkOption;
in
{
  options = {
    perSystem = mkPerSystemOption ({ config, self', inputs', pkgs, system, ... }: {
      options = {
        document.source = mkOption {
          type = types.path;
        };
        document.mainFile = mkOption {
          type = types.str;
          default = "main";
        };
        document.texlive = mkOption {
          type = types.package;
          default = pkgs.texlive.combine ({
            inherit (pkgs.texlive) scheme-basic latexmk pgf fontspec
              latexindent lipsum hyperref anysize natbib fancyhdr
              multirow xcolor soul parskip etoolbox mathtools amsmath
              amstex dirtytalk float enumitem svg polyglossia babel-hungarian babel
              latex-uni8 graphics geometry biber biblatex;
          });
        };
        document.font = mkOption {
          type = types.package;
          default = pkgs.recursive;
        };
      };

      config = let
        mainFile = config.document.mainFile;
      in {
        packages.document = pkgs.stdenvNoCC.mkDerivation {
          name = "latex-document";
          src = config.document.source;
          buildInputs = [ pkgs.coreutils config.document.texlive config.document.font ];
          phases = [ "unpackPhase" "buildPhase" "installPhase" ];
          buildPhase = ''
            mkdir -p ./build
            TEMP="$(mktemp -d)"
            build () {
              env TEXMFHOME="$TEMP/.cache" \
                TEXMFVAR="$TEMP/.cache/texf-var" \
                OSFONTDIR=${config.document.font}/share/fonts \
                latexmk -interaction=nonstopmode -pdf -lualatex \
                -outdir="./build" -synctex=1 \
                ${mainFile}.tex
            }

            echo "[BUILD] First run"
            build
            echo "[BUILD] Second run"
            build
          '';
          installPhase = ''
            mkdir -p $out
            mv -v ./build/*.pdf $out/.
          '';
        };

        devShells.document = pkgs.mkShell {
          name = "latex-document-shell";
          buildInputs = [ config.document.texlive pkgs.texlab ];
        };
      };
    });
  };
}
