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

  config.home.packages = lib.optionals config.dotfiles.ghcCoreTools.enable [
    inputs.treehouse.packages.${system}.treehouse
    inputs.coreviewer.packages.${system}.coreviewer
  ];
}
