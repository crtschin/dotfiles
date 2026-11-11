{
  config,
  pkgs,
  ...
}:
{
  programs = {
    brave.package = config.lib.nixGL.wrap pkgs.brave;
    firefox.package = config.lib.nixGL.wrap pkgs.firefox;
    kitty.package = config.lib.nixGL.wrap pkgs.kitty;
  };
  targets.genericLinux = {
    nixGL = {
      packages = pkgs.nixgl;
      defaultWrapper = "mesa";
      offloadWrapper = "mesaPrime";
      installScripts = [
        "mesa"
        "mesaPrime"
      ];
    };
  };
}
