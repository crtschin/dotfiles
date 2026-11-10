{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.theme;
  modes = builtins.attrNames pkgs.rice.palettes;
  stateDir = "${config.xdg.stateHome}/theme";
in
{
  options.theme = {
    files = lib.mkOption {
      type = lib.types.attrsOf (lib.types.functionTo lib.types.lines);
      default = { };
      description = ''
        Files that differ per mode, as functions of `{ mode, palette }`. Each is
        readable at `''${config.theme.current}/<name>`.
      '';
    };
    current = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "${stateDir}/current";
      description = "Directory holding the files of the active mode.";
    };
    onSwitch = lib.mkOption {
      type = lib.types.lines;
      default = "";
      description = ''
        Commands run after every mode switch, once the files of the new mode
        are in place. `$mode` holds the new mode.
      '';
    };
  };

  config = {
    xdg.configFile = lib.mkMerge (
      map (
        mode:
        lib.mapAttrs' (
          name: f:
          lib.nameValuePair "theme/${mode}/${name}" {
            text = f {
              inherit mode;
              palette = pkgs.rice.palettes.${mode};
            };
          }
        ) cfg.files
      ) modes
    );

    # darkman runs its scripts concurrently.
    services.darkman = {
      enable = true;
      scripts.theme = ''
        case "$1" in
          light) mode=light ;;
          *) mode=dark ;;
        esac
        ${lib.getExe' pkgs.coreutils "mkdir"} -p ${stateDir}
        ${lib.getExe' pkgs.coreutils "ln"} -sfn ${config.xdg.configHome}/theme/"$mode" ${cfg.current}
        ${lib.getExe pkgs.dconf} write /org/gnome/desktop/interface/color-scheme "'prefer-$mode'"
        ${cfg.onSwitch}
      '';
    };

    # A home file would reset the mode on every switch.
    home.activation.themeCurrent = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      if [[ ! -e ${cfg.current} ]]; then
        run mkdir -p ${stateDir}
        run ln -sfn ${config.xdg.configHome}/theme/dark ${cfg.current}
      fi
    '';
  };
}
