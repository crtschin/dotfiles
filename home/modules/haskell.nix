# The helix module wires treehouse as an LSP by store path, which leaves it off
# PATH. This module puts it there, so the binary is runnable by hand.
{
  config,
  lib,
  inputs,
  system,
  ...
}:
{
  options.dotfiles.ghcCoreTools.enable = lib.mkEnableOption "the GHC Core inspection tools";

  config = lib.mkIf config.dotfiles.ghcCoreTools.enable {
    home.packages = [
      inputs.treehouse.packages.${system}.treehouse
    ];
  };
}
