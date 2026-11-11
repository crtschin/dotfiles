{ inputs, ... }:
{
  nixpkgs = {
    config.allowUnfree = true;
    overlays = [
      inputs.nix-rice.overlays.default
      # nixGL's own overlay reads the deprecated `pkgs.system`.
      (
        final: _:
        let
          isIntelX86Platform = final.stdenv.hostPlatform.system == "x86_64-linux";
        in
        {
          nixgl =
            (import "${inputs.nixgl}/default.nix" {
              pkgs = final;
              enable32bits = isIntelX86Platform;
              enableIntelX86Extensions = isIntelX86Platform;
            }).override
              {
                # nixGL's check phase calls pcregrep, but nixpkgs dropped pcre.
                pcre = final.writeShellScriptBin "pcregrep" ''exec ${final.lib.getExe' final.pcre2 "pcre2grep"} "$@"'';
              };
        }
      )
      inputs.helix-crtschin.overlays.default
      # The pinned perl scanner defines its own bsearch, which clashes with
      # glibc's C23 macro of the same name.
      (_: prev: {
        helix = prev.helix.override {
          grammarOverlays = [
            (_: grammars: {
              perl = grammars.perl.overrideAttrs (oa: {
                FLAGS = oa.FLAGS ++ [ "-std=gnu17" ];
              });
            })
          ];
        };
      })
      inputs.awesome-neovim-plugins.overlays.default
      (import ./overlays/rice.nix)
    ];
  };
}
