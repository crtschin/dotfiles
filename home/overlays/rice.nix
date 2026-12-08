final: _:
let
  inherit (final.lib.nix-rice) color palette;

  brighten = 20;
  darken = 20;

  themeNameToThemePath = name: "${final.kitty-themes}/share/kitty-themes/themes/${name}.conf";

  # Modified from the following to change the path to the theme
  # https://github.com/bertof/nix-rice/blob/main/kitty-themes.nix
  parseTheme =
    path:
    let
      file_contents = final.lib.strings.fileContents path;
      file_lines = final.lib.strings.splitString "\n" file_contents;
      line_parser = builtins.match " *([A-z0-9_]+) +(#[A-z0-9_]+) *";
      result_filter = r: builtins.isList r && builtins.length r == 2;
      result_mapper =
        r:
        let
          key = builtins.head r;
          value = color.hexToRgba (final.lib.lists.last r);
        in
        {
          "${key}" = value;
        };
    in
    builtins.foldl' final.lib.attrsets.recursiveUpdate { } (
      builtins.map result_mapper (builtins.filter result_filter (builtins.map line_parser file_lines))
    );

  mkColorPalette =
    theme:
    let
      normal = palette.defaultPalette // {
        black = theme.color0;
        red = theme.color1;
        green = theme.color2;
        yellow = theme.color3;
        blue = theme.color4;
        magenta = theme.color5;
        cyan = theme.color6;
        white = theme.color7;
      };
    in
    {
      inherit normal;
      bright = palette.brighten brighten normal // {
        black = theme.color8;
        red = theme.color9;
        green = theme.color10;
        yellow = theme.color11;
        blue = theme.color12;
        magenta = theme.color13;
        cyan = theme.color14;
        white = theme.color15;
      };
      dark = palette.darken darken normal;
      primary = {
        inherit (theme) background foreground;
        inherit theme;
        bright_foreground = color.brighten brighten theme.foreground;
        dim_foreground = color.darken darken theme.foreground;
        bright_background = color.brighten brighten theme.background;
        dim_background = color.darken darken theme.background;
      };
    }
    // theme;

  mkExtendedColorPalette =
    colorPalette:
    palette.toRgbHex {
      inherit (colorPalette)
        normal
        bright
        dark
        primary
        ;
    }
    // palette.toRgbHex {
      inherit (colorPalette)
        color0
        color1
        color2
        color3
        color4
        color5
        color6
        color7
        color8
        color9
        color10
        color11
        color12
        color13
        color14
        color15
        background
        foreground
        cursor
        selection_background
        selection_foreground
        ;
    };

  themeNames = {
    dark = "GruvboxMaterialDarkSoft";
    light = "GitHub_Light";
  };
in
{
  rice = {
    inherit themeNames;
    palettes = builtins.mapAttrs (
      _: name: mkExtendedColorPalette (mkColorPalette (parseTheme (themeNameToThemePath name)))
    ) themeNames;
    font = {
      normal = {
        name = "FiraCode";
        package = final.fira-code;
        size = 12;
        weight = 500;
      };
      monospace = {
        name = "FiraCode";
        package = final.fira-code;
        size = 12;
        weight = 500;
      };
      icons = {
        names = [
          "Font Awesome 7 Free"
          "Font Awesome 7 Brands"
        ];
        package = final.font-awesome;
      };
    };
    opacity = 0.95;
  };
}
