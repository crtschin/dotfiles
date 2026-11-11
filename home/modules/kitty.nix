{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  keys = import ./keys.nix { inherit lib; };
  autoThemes = {
    inherit (pkgs.rice.themeNames) dark light;
    no-preference = pkgs.rice.themeNames.dark;
  };
  copyAutoTheme =
    mode: name:
    let
      src = pkgs.writeText "kitty-${mode}-theme.auto.conf" ''
        include ${pkgs.kitty-themes}/share/kitty-themes/themes/${name}.conf
      '';
      dest = "${config.xdg.configHome}/kitty/${mode}-theme.auto.conf";
    in
    ''
      if ! cmp -s ${src} ${dest}; then
        run install -Dm644 ${src} ${dest}
        changed=1
      fi
    '';
in
{
  home.sessionVariables.TERMINAL = "${lib.getExe config.programs.kitty.package} --single-instance";

  # Copied, not linked. kitty re-reads an auto theme only when its mtime grows,
  # and store files have mtime 1.
  home.activation.kittyAutoThemes = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    changed=
    ${lib.concatStrings (lib.mapAttrsToList copyAutoTheme autoThemes)}
    if [[ -n $changed ]]; then
      run ${lib.getExe' pkgs.procps "pkill"} -USR1 -u "$USER" kitty || true
    fi
  '';

  programs = {
    kitty = {
      enable = true;
      font = {
        name = pkgs.rice.font.monospace.name;
        size = 14;
      };
      settings = {
        # Requests over the TTY would let any program printing to a window, even
        # over SSH, drive kitty. The socket sits in the per-user runtime dir.
        allow_remote_control = "socket-only";
        listen_on = "unix:\${XDG_RUNTIME_DIR}/kitty-{kitty_pid}";
        clear_all_shortcuts = true;
        copy_on_select = true;
        cursor_shape = "block";
        cursor_trail = 3;
        cursor_trail_decay = "0.1 0.4";
        disable_ligatures = "cursor";
        enable_audio_bell = true;
        scrollback_lines = 10000;
        shell = lib.getExe pkgs.fish;
        shell_integration = "no-cursor";
        strip_trailing_spaces = "always";
        tab_bar_style = "powerline";
        tab_powerline_style = "slanted";
        update_check_interval = 0;
        visual_bell_duration = "0.5";
      };
      quickAccessTerminalConfig = { };
      # ctrl+alt+y focuses the yard tab, or opens it.
      keybindings =
        inputs.private.yard.kittyKeybindings
        // (with keys; {
          ${terminal left} = "previous_tab";
          ${terminal arrows.left} = "previous_tab";
          ${terminal right} = "next_tab";
          ${terminal arrows.right} = "next_tab";
          ${terminalMove left} = "move_tab_backward";
          ${terminalMove arrows.left} = "move_tab_backward";
          ${terminalMove right} = "move_tab_forward";
          ${terminalMove arrows.right} = "move_tab_forward";
          ${terminal newTab} = "new_tab";
          ${terminal closeTab} = "close_tab";
          ${terminal back} = "goto_tab -1";
          ${terminal detachTab} = "detach_tab";

          # The scrollback pager has its own top and bottom.
          ${terminalKey "alt" pageUp} = "scroll_page_up";
          ${terminalKey "alt" pageDown} = "scroll_page_down";
          ${terminal up} = "scroll_page_up";
          ${terminal arrows.up} = "scroll_page_up";
          ${terminal down} = "scroll_page_down";
          ${terminal arrows.down} = "scroll_page_down";
          ${terminal scrollback} = "show_scrollback";

          ${terminal copy} = "copy_to_clipboard";
          ${terminal paste} = "paste_from_clipboard";
          ${terminal fontUp} = "change_font_size all +2.0";
          ${terminal fontDown} = "change_font_size all -2.0";
        });
    };
  };
}
