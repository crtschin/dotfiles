{
  config,
  pkgs,
  inputs,
  ...
}:
{
  xdg.configFile."dunst/dunstrc.d/90-theme.conf".source =
    config.lib.file.mkOutOfStoreSymlink "${config.theme.current}/dunst.conf";

  theme = {
    files."dunst.conf" =
      { palette, ... }:
      let
        colors = ''
          background = "${palette.background}"
          foreground = "${palette.foreground}"
        '';
      in
      ''
        [global]
        separator_color = "${palette.normal.black}"
        frame_color = "${palette.normal.blue}"

        [urgency_low]
        ${colors}
        [urgency_normal]
        ${colors}
        [urgency_critical]
        ${colors}
      '';
    onSwitch = ''
      ${config.systemd.user.systemctlPath} --user try-reload-or-restart dunst.service
    '';
  };

  services = {
    dunst = {
      enable = true;
      settings = {
        global = {
          # Deliberately larger than rice's monospace size: notifications are read
          # at a glance from across the room, not leaned into like a terminal.
          font = "${pkgs.rice.font.monospace.name} 14";
          markup = "full";
          # dunst parses the escape itself. A real newline here would split the
          # value across two lines and break parsing.
          format = "<b>%s</b>\\n%b";
          sort = "yes";
          indicate_hidden = "yes";
          alignment = "center";
          show_age_threshold = 60;
          word_wrap = "yes";
          ignore_newline = "no";
          # Replaces the pre-1.7 `geometry = "200x5-6+30"`, whose height field was a
          # notification count and whose negative x meant right-anchored.
          # A `(min, max)` range lets the box grow to fit the body; a bare int
          # pins it and wraps long messages into a sliver.
          width = "(300, 550)";
          notification_limit = 5;
          origin = "top-right";
          offset = "(6, 30)";
          transparency = 0;
          idle_threshold = 120;
          # `follow` overrides `monitor`, so monitor is omitted.
          follow = "mouse";
          sticky_history = "yes";
          line_height = 0;
          separator_height = 2;
          padding = 8;
          horizontal_padding = 8;
          frame_width = 1;
          # dunst grabs these through X11, so under sway they do nothing. Bind
          # dunstctl in the compositor instead.
          close = "ctrl+space";
          close_all = "ctrl+shift+space";
          history = "ctrl+grave";
          context = "ctrl+shift+period";
        };
        urgency_low = {
          timeout = 5;
        };
        urgency_normal = {
          timeout = 20;
        };
        urgency_critical = {
          timeout = 0;
        };
      };
    };
  };
}
