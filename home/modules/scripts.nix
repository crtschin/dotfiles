{ pkgs, lib, ... }:
let
  writeClickPython3Bin =
    name: settings: body:
    let
      allSettings = settings // {
        libraries = (settings.libraries or [ ]) ++ [ pkgs.python3Packages.click ];
        flakeIgnore = (settings.flakeIgnore or [ ]) ++ [
          "E501" # line too long
          "E265" # block comment should start with '# '
        ];

      };
      bin = pkgs.writers.writePython3Bin name allSettings body;
      envVar = "_${lib.replaceStrings [ "-" ] [ "_" ] (lib.toUpper name)}_COMPLETE";
    in
    pkgs.symlinkJoin {
      name = "${name}-with-completions";
      paths = [ bin ];
      postBuild = ''
        if [ -x $out/bin/${name} ]; then
          mkdir -p $out/share/fish/vendor_completions.d
          ${envVar}=fish_source $out/bin/${name} \
            > $out/share/fish/vendor_completions.d/${name}.fish || true
        fi
      '';
    };

  cabal-dep-paths = writeClickPython3Bin "cabal-dep-paths" { } (
    builtins.readFile ./scripts/cabal-dep-paths.py
  );

  mkShellScript =
    name: runtimeInputs:
    pkgs.writeShellApplication {
      inherit name runtimeInputs;
      text = builtins.readFile ./scripts/${name}.sh;
    };

  # The runtime inputs of each ./scripts/<name>.sh.
  shellScripts = lib.mapAttrs mkShellScript {
    echoserver = [ ];
    giffify = [ pkgs.ffmpeg ];
    git-swing = [ pkgs.git ];
    git-duw = [
      pkgs.git
      pkgs.gh
      pkgs.jq
    ];
    git-reroot = [ pkgs.git ];
    git-reauthor = [ pkgs.git ];
    git-to-worktree = [ pkgs.git ];
    repeat = [ ];
  };
in
{
  home.packages = [ cabal-dep-paths ] ++ lib.attrValues shellScripts;
}
