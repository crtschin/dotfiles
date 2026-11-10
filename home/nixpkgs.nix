{ inputs, ... }:
{
  nixpkgs = {
    config.allowUnfree = true;
    overlays = [
      inputs.nix-rice.overlays.default
      inputs.nixgl.overlay
      # nixGL's check phase calls pcregrep, but nixpkgs dropped pcre.
      (final: prev: {
        nixgl = prev.nixgl.override {
          pcre = final.writeShellScriptBin "pcregrep" ''exec ${final.pcre2}/bin/pcre2grep "$@"'';
        };
      })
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
      (import ./overlays/entry.nix)
      (import ./overlays/rice.nix)
    ];
  };
}
