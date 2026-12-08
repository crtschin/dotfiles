{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  rgbTheme = pkgs.rice.palettes.dark;
  keys = import ./keys.nix { inherit lib; };
  modifier = keys.swayModifier;
  workspaces = {
    code = "1: code";
    web = "3: web";
    music = "9: music";
  };
  terminal = config.home.sessionVariables.TERMINAL;
  # home-manager's own escape hatch for hosts where the user manager is the
  # distro's systemd rather than the one in this closure.
  systemctl = config.systemd.user.systemctlPath;
  wpctl = lib.getExe' pkgs.wireplumber "wpctl";
  toLockColor = color: lib.strings.removePrefix "#" color;
  # Cycles through the active outputs, so it works whichever side the other
  # monitor is docked on (see kanshi `side`).
  moveWorkspaceToNextOutput = pkgs.writeShellApplication {
    name = "sway-move-workspace-to-next-output";
    runtimeInputs = [
      pkgs.sway
      pkgs.jq
    ];
    text = ''
      swaymsg move workspace to output "$(swaymsg -t get_outputs | jq -r '[.[] | select(.active)] as $o | $o[(($o | map(.focused) | index(true)) + 1) % ($o | length)].name')"
    '';
  };
  lockCommand = lib.concatStrings [
    # Resolve swaylock off PATH rather than pinning the nixpkgs store path.
    # nixpkgs' swaylock links nixpkgs' libpam, which loads pam_unix.so from
    # its own store lib/security and shells out to a non-setuid unix_chkpwd,
    # so it can never read /etc/shadow on a non-NixOS host and rejects every
    # password. The distro swaylock uses the distro's setuid helper.
    "exec swaylock"
    " -n"
    " -c ${toLockColor rgbTheme.background}"
    " --font ${pkgs.rice.font.monospace.name}"
    " --text-color ${toLockColor rgbTheme.foreground}"
    " --text-clear-color ${toLockColor rgbTheme.foreground}"
    " --text-ver-color ${toLockColor rgbTheme.foreground}"
    " --text-wrong-color ${toLockColor rgbTheme.foreground}"
    " --key-hl-color ${toLockColor rgbTheme.normal.green}"
    " --bs-hl-color ${toLockColor rgbTheme.normal.yellow}"
    " --ring-clear-color ${toLockColor rgbTheme.normal.yellow}"
    " --ring-color ${toLockColor rgbTheme.normal.cyan}"
    " --ring-ver-color ${toLockColor rgbTheme.normal.white}"
    " --ring-wrong-color ${toLockColor rgbTheme.normal.red}"
    " --inside-clear-color ${toLockColor rgbTheme.background}"
    " --inside-color ${toLockColor rgbTheme.background}"
    " --inside-ver-color ${toLockColor rgbTheme.background}"
    " --inside-wrong-color ${toLockColor rgbTheme.background}"
    " --line-clear-color ${toLockColor rgbTheme.normal.black}"
    " --line-color ${toLockColor rgbTheme.normal.black}"
    " --line-ver-color ${toLockColor rgbTheme.normal.black}"
    " --line-wrong-color ${toLockColor rgbTheme.normal.black}"
    " --image ~/Pictures/Wallpapers/background.png"
  ];
in
{
  home.packages = with pkgs; [
    swaybg
    wl-clipboard
    grim
  ];

  # xdg-desktop-portal caches its environment for its whole lifetime. Activated
  # before sway publishes the session env, it comes up with an empty
  # XDG_CURRENT_DESKTOP, fails the `UseIn=sway` gate in wlr.portal, and exposes no
  # Screenshot interface, so callers hang rather than error. The exec in extraConfig
  # fixes the env for portals activated after sway starts. This unit covers one left
  # running from earlier in the login session.
  #
  # The frontend alone is enough. It re-activates the wlr backend on demand.
  systemd.user.services = {
    xdg-desktop-portal-reload = {
      Unit = {
        Description = "Restart xdg-desktop-portal with the sway session environment";
        After = [ "sway-session.target" ];
      };
      Service = {
        Type = "oneshot";
        ExecStart = "${systemctl} --user restart xdg-desktop-portal.service";
      };
      Install.WantedBy = [ "sway-session.target" ];
    };
  };

  # Nothing here defines sway-session.target, so a host missing its distro's
  # sway-systemd integration would boot into a session where waybar, kanshi and the
  # portal reload never start, with nothing to say why. Catch it at switch time.
  home.activation = {
    checkSwaySessionTarget = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if ! ${systemctl} --user list-unit-files sway-session.target > /dev/null 2>&1; then
        warnEcho "sway-session.target not found. Install your distro's sway-systemd integration, or waybar, kanshi and xdg-desktop-portal-reload will not start."
      fi
    '';
  };

  programs = {
    waybar = {
      enable = true;
    };
    wofi = {
      enable = true;
      style = builtins.readFile (inputs.wofi-themes + "/themes/gruvbox.css");
      settings = {
        layer = "overlay";
        allow_markup = true;
      };
    };
  };
  wayland = {
    windowManager = {
      sway = {
        enable = true;
        package = pkgs.sway;
        checkConfig = false;
        # Both hosts already bootstrap the session from /etc/sway/config.d, included
        # below: Fedora through sway-systemd's session.sh, NixOS through the
        # nixos.conf that programs.sway writes. Either one starts and stops
        # sway-session.target, so a home-manager copy would give it two supervisors.
        systemd.enable = false;
        wrapperFeatures = {
          gtk = false;
          base = true;
        };
        extraConfig = ''
          # sway never sets XDG_CURRENT_DESKTOP itself. NixOS' nixos.conf forwards it
          # by name from sway's environ, which a bare `exec sway` from a TTY leaves
          # unset, so nothing reaches the session env and wlr.portal's `UseIn=sway`
          # gate fails. Assign it outright, above the include: sway defers every
          # `exec` to one FIFO queue and forks each without waiting, so this must be
          # queued before the included file starts sway-session.target. Fedora's
          # session.sh exports the variable itself, making this a no-op there.
          exec ${lib.getExe' pkgs.dbus "dbus-update-activation-environment"} --systemd XDG_CURRENT_DESKTOP=sway

          include /etc/sway/config.d/*

          for_window [class=".*"] border pixel 2
          # Opened from waybar's clock, so the cursor is on the clock. Sway keeps
          # the window on screen, which leaves its top edge under the bar.
          for_window [app_id="gsimplecal"] move position cursor, move down 24 px
          for_window [app_id="waybar-popup"] floating enable, resize set 60 ppt 70 ppt, move position center

          smart_gaps on
          gaps inner 10

          output * bg ${rgbTheme.primary.dim_background} solid_color
        '';
        config = {
          assigns = {
            ${workspaces.music} = [
              { class = "Spotify"; }
            ];
            ${workspaces.web} = [
              { app_id = "firefox"; }
              { instance = "brave-browser"; }
            ];
            # The `codes` aliases run `code` with no ozone flag, so VS Code comes up
            # as XWayland with WM_CLASS `Code` and no app_id.
            ${workspaces.code} = [
              { app_id = "code"; }
              { class = "Code"; }
            ];
          };
          fonts = {
            names = [
              (lib.concatStringsSep ", " (
                [ pkgs.rice.font.monospace.name ]
                ++ pkgs.rice.font.icons.names
                ++ [
                  "DejaVu Sans Mono"
                  "Monospace"
                ]
              ))
            ];
            size = "${toString pkgs.rice.font.monospace.size}";
          };
          keybindings = lib.mkOptionDefault {
            "${modifier}+p" = "exec PATH=~/.nix-profile/bin:$PATH ${lib.getExe pkgs.wofi} --show run,drun";
            "${modifier}+${keys.closeWindow}" = "kill";
            "${modifier}+${keys.newWindow}" = "exec PATH=~/.nix-profile/bin:$PATH ${terminal}";
            "${modifier}+Shift+${keys.newWindow}" =
              "exec PATH=~/.nix-profile/bin:$PATH ${terminal} quick-access-terminal";
            "${modifier}+${keys.back}" = "workspace back_and_forth";
            "${modifier}+Ctrl+${keys.left}" = "workspace prev_on_output";
            "${modifier}+Ctrl+${keys.right}" = "workspace next_on_output";
            "${modifier}+Ctrl+${keys.arrows.left}" = "workspace prev_on_output";
            "${modifier}+Ctrl+${keys.arrows.right}" = "workspace next_on_output";
            "${modifier}+Ctrl+Shift+${keys.left}" = "move container to workspace prev_on_output";
            "${modifier}+Ctrl+Shift+${keys.right}" = "move container to workspace next_on_output";
            "${modifier}+Ctrl+Shift+${keys.arrows.left}" = "move container to workspace prev_on_output";
            "${modifier}+Ctrl+Shift+${keys.arrows.right}" = "move container to workspace next_on_output";
            "${modifier}+c" = "workspace ${workspaces.code}";
            "${modifier}+b" = "workspace ${workspaces.web}";
            "${modifier}+s" = "workspace ${workspaces.music}";
            "${modifier}+Shift+c" = "move container to workspace ${workspaces.code}";
            "${modifier}+Shift+b" = "move container to workspace ${workspaces.web}";
            "${modifier}+Shift+s" = "move container to workspace ${workspaces.music}";
            "${modifier}+Shift+r" = "reload";
            # Shift+l stays the default move-right, next to Shift+h/j/k.
            "${modifier}+Escape" = lockCommand;
            "${modifier}+Shift+t" = "exec ${lib.getExe pkgs.darkman} toggle";
            "${modifier}+m" = "exec ${lib.getExe moveWorkspaceToNextOutput}";
            "${modifier}+Shift+p" = "exec ${lib.getExe config.services.flameshot.package} gui";
            "XF86AudioRaiseVolume" = "exec ${wpctl} set-volume --limit 1 @DEFAULT_AUDIO_SINK@ 5%+";
            "XF86AudioLowerVolume" = "exec ${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-";
            "XF86AudioStop" = "exec ${lib.getExe pkgs.playerctl} play-pause";
            "XF86AudioMute" = "exec ${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle";
            # F13-F16 under xkb's evdev keysyms, sent by the G502 X onboard
            # profile from G8, G7, G6 and the button behind the wheel.
            "XF86Tools" = "workspace prev_on_output";
            "XF86Launch5" = "workspace next_on_output";
            "XF86Launch6" = "exec ${lib.getExe pkgs.playerctl} play-pause";
            "XF86Launch7" = "exec ${lib.getExe config.services.flameshot.package} gui";
            # Duplicates of p (as an X11 dmenu) and q.
            "${modifier}+d" = null;
            "${modifier}+Shift+q" = null;
            "${modifier}+e" = null;
            "${modifier}+v" = null;
            "${modifier}+w" = null;
          };
          colors =
            let
              inactive = {
                border = rgbTheme.normal.black;
                background = rgbTheme.normal.black;
                text = rgbTheme.normal.yellow;
                indicator = rgbTheme.normal.magenta;
                childBorder = rgbTheme.normal.black;
              };
            in
            {
              focused = {
                border = rgbTheme.normal.green;
                background = rgbTheme.normal.green;
                text = rgbTheme.normal.black;
                indicator = rgbTheme.normal.magenta;
                childBorder = rgbTheme.normal.green;
              };
              focusedInactive = inactive;
              unfocused = inactive;
              urgent = {
                border = rgbTheme.normal.red;
                background = rgbTheme.normal.red;
                text = rgbTheme.normal.white;
                indicator = rgbTheme.normal.red;
                childBorder = rgbTheme.normal.red;
              };
            };
          startup = [
            { command = terminal; }
            { command = lib.getExe config.programs.firefox.finalPackage; }
            { command = lib.getExe pkgs.spotify; }
            # A reload re-applies sway's own output config over kanshi's, and
            # kanshi only re-applies on hotplug.
            {
              command = "${lib.getExe' config.services.kanshi.package "kanshictl"} reload";
              always = true;
            }
          ];
          bars = [ ];
          # Scoped to the device so the TrackPoint keeps adaptive acceleration.
          input."1133:16543:Logitech_G502_X_LS" = {
            accel_profile = "flat";
            pointer_accel = "0";
          };
          inherit modifier terminal;
          inherit (keys)
            left
            down
            up
            right
            ;
        };
      };
    };
  };
}
