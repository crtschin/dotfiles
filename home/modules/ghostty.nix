{
  config,
  pkgs,
  inputs,
  ...
}:
let
  mkTheme = palette: {
    palette = map (i: "${toString i}=${palette."color${toString i}"}") (builtins.genList (i: i) 16);
    background = palette.primary.background;
    foreground = palette.primary.foreground;
    cursor-color = palette.primary.foreground;
    cursor-text = palette.primary.background;
    selection-background = palette.primary.foreground;
    selection-foreground = palette.primary.background;
  };
in
{
  programs = {
    ghostty = {
      enable = true;
      enableFishIntegration = true;
      installBatSyntax = true;
      settings = {
        theme = "light:my-github-light,dark:my-gruvbox";
        font-size = pkgs.rice.font.monospace.size;
        font-family = pkgs.rice.font.monospace.name;
        command = "${pkgs.fish}/bin/fish";
      };
      themes = {
        my-gruvbox = mkTheme pkgs.rice.palettes.dark;
        my-github-light = mkTheme pkgs.rice.palettes.light;
      };
    };
  };
}
