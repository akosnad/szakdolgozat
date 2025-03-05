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
              latex-uni8 graphics geometry biber biblatex tocloft titlesec adjustbox
              bookmark url csquotes listings listings-ext sourcecodepro silence
              biblatex-ieee ly1 metafont;
          });
        };
        document.font = mkOption {
          type = types.package;
          default = pkgs.recursive;
        };
      };

      config =
        let
          mainFile = config.document.mainFile;
          buildCommand = /* sh */ ''
            latexmk -interaction=nonstopmode -pdf -lualatex \
            -outdir="./build" -synctex=1 \
            "${mainFile}.tex"
          '';
        in
        {
          packages.document = pkgs.stdenvNoCC.mkDerivation {
            name = "latex-document";
            src = config.document.source;
            buildInputs = [ pkgs.coreutils config.document.texlive config.document.font ];
            phases = [ "unpackPhase" "buildPhase" "installPhase" ];
            buildPhase = ''
              set -o errexit
              mkdir -p ./build

              TEMP="$(mktemp -d)"
              cleanup () {
                if [ -d "$TEMP" ]; then
                  rm -rf "$TEMP"
                fi
              }
              trap cleanup EXIT

              build () {
                env TEXMFHOME="$TEMP/.cache" \
                  TEXMFVAR="$TEMP/.cache/texf-var" \
                  OSFONTDIR=${config.document.font}/share/fonts \
                  ${buildCommand}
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

          devShells.document =
            let
              doc-watcher = pkgs.writeShellApplication {
                name = "doc-watcher";
                runtimeInputs = with pkgs; [ watchexec coreutils ] ++ [ config.document.texlive ];
                text = ''
                  export OSFONTDIR="${config.document.font}/share/fonts"
                  watchexec -r -w . -i 'build/*' -- \
                    ${buildCommand}
                '';
              };
            in
            pkgs.mkShell {
              name = "latex-document-shell";
              buildInputs = [ config.document.texlive pkgs.texlab doc-watcher ];
            };
        };
    });
  };
}
