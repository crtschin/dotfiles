{
  config,
  lib,
  pkgs,
  ...
}:
let
  wpctl = lib.getExe' pkgs.wireplumber "wpctl";
  dunstctl = lib.getExe' config.services.dunst.package "dunstctl";
  dndStatus = pkgs.writeShellScript "waybar-dnd" ''
    if [ "$(${dunstctl} is-paused)" = true ]; then
      echo '{"text": "\uf1f6", "class": "paused", "tooltip": "Notifications paused"}'
    else
      echo '{"text": "\uf0f3", "tooltip": "Notifications on"}'
    fi
  '';
  # Covers both the kernel OOM killer and systemd-oomd, which kills whole
  # cgroups from userspace and so never shows up in /proc/vmstat's oom_kill.
  oomStatus = pkgs.writeShellApplication {
    name = "waybar-oom";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      # Not in $XDG_RUNTIME_DIR, which logout wipes.
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/waybar-oom-dismissed"
      boot=$(cat /proc/sys/kernel/random/boot_id)
      if [ "''${1-}" = ack ]; then
        mkdir -p "$(dirname "$state")"
        echo "$boot $(date +%s.%N)" >"$state"
        exit
      fi
      args=(-b -q --no-pager -o short)
      since=$(sed -n "s/^$boot \([0-9.]*\)$/\1/p" "$state" 2>/dev/null || true)
      if [ -n "$since" ]; then
        args+=(--since "@$since")
      fi
      kills=$({
        journalctl "''${args[@]}" \
          _TRANSPORT=kernel + _SYSTEMD_UNIT=systemd-oomd.service \
          -g 'Killed (process|/)' || true
      } |
        sed -E \
          -e 's/^(\S+ \S+ \S+) .*Killed process [0-9]+ \((.*)\) total-vm.*/\1 \2/' \
          -e 's/^(\S+ \S+ \S+) .*Killed \S*\/([^/ ]+) due to.*/\1 \2/')
      new=$(printf '%s' "$kills" | grep -c . || true)
      if [ "$new" -gt 0 ]; then
        printf '%s' "$kills" | tail -n 10 |
          jq -Rsc --arg n "$new" '{text: "OOM \($n)", class: "critical", tooltip: "Killed (click to dismiss):\n\(rtrimstr("\n"))"}'
      else
        echo '{"text": ""}'
      fi
    '';
  };
  # Waybar's own memory module derives its states from RAM alone, but with swap
  # full the remaining RAM is all the headroom left.
  memoryStatus = pkgs.writeShellApplication {
    name = "waybar-memory";
    runtimeInputs = [ pkgs.gawk ];
    text = ''
      awk '
        { kb[$1] = $2 }
        END {
          g = 1024 * 1024
          total = kb["MemTotal:"]; used = total - kb["MemAvailable:"]
          swapTotal = kb["SwapTotal:"]; swapUsed = swapTotal - kb["SwapFree:"]
          ram = 100 * used / total
          swap = swapTotal ? 100 * swapUsed / swapTotal : 0
          class = ""
          if (ram >= 90 || (ram >= 75 && swap >= 90)) class = "critical"
          else if (ram >= 75) class = "warning"
          numbers = sprintf("%.1fG/%.1fG ", used / g, total / g)
          printf "{\"text\": \"%s\", \"alt\": \"%s\", \"class\": \"%s\", \"percentage\": %d, ", class ? numbers : "", numbers, class, ram
          printf "\"tooltip\": \"RAM %.1fG/%.1fG\\nSwap %.1fG/%.1fG\"}\n", used / g, total / g, swapUsed / g, swapTotal / g
        }
      ' /proc/meminfo
    '';
  };
  mpris = {
    # dynamic-len drops any field that does not fit whole, which
    # blanks long podcast titles.
    title-len = 30;
    artist-len = 15;
    dynamic-order = [
      "title"
      "artist"
    ];
    player-icons = {
      default = "";
      mpv = "";
    };
    status-icons = {
      paused = "";
    };
    ignored-players = [
      "firefox"
      "brave"
    ];
  };
  # Groups default to the orientation across the bar's.
  group = modules: {
    orientation = "inherit";
    inherit modules;
  };
  # Through sway, so the terminal is not left in waybar's cgroup, where a
  # waybar restart would take down every window of a kitty it started.
  popup =
    cmd:
    "${lib.getExe' config.wayland.windowManager.sway.package "swaymsg"} exec '${config.home.sessionVariables.TERMINAL} --class waybar-popup ${cmd}'";
in
{
  programs = {
    waybar = {
      settings = {
        mainBar = {
          layer = "top";
          position = "top";
          output = [
            "*"
          ];
          modules-left = [
            "sway/workspaces"
            "sway/mode"
          ];
          modules-center = [
            "group/media"
            "sway/window"
          ];
          "group/media" = group [
            "mpris#icon"
            "mpris#text"
          ];
          modules-right = [
            "group/status"
            "group/audio"
            "group/system"
            "group/net"
          ];
          "group/status" = group [
            "privacy"
            "custom/dnd"
            "clock"
          ];
          "group/audio" = group [
            "pulseaudio"
            "wireplumber#mic"
            "backlight"
          ];
          "group/system" = group [
            "cpu"
            "custom/memory"
            "custom/oom"
          ];
          "group/net" = group [
            "network"
            "battery"
          ];
          pulseaudio = {
            format = "{icon}";
            format-bluetooth = "{icon} ";
            format-muted = "";
            format-alt = "{volume}% {icon}";
            format-alt-click = "click-right";
            tooltip-format = "{volume}% {desc}";
            format-icons = {
              "headphone" = "";
              "headset" = "";
              "phone" = "";
              "phone-muted" = "";
              "default" = [
                ""
                ""
              ];
            };
            "scroll-step" = 1;
            "on-click" = "${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle";
            "on-click-middle" = "pavucontrol";
          };
          "wireplumber#mic" = {
            node-type = "Audio/Source";
            format = "";
            format-muted = "";
            on-click = "${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
            on-click-middle = "pavucontrol --tab=4";
          };
          # Split so the text label hides on its own when a player reports no
          # metadata, instead of leaving a space after the icon.
          "mpris#icon" = mpris // {
            format = "{player_icon}";
            format-paused = "{status_icon}";
          };
          "mpris#text" = mpris // {
            format = "{dynamic}";
          };
          "sway/workspaces" = {
            disable-scroll = true;
            on-click = "activate";
            format = "{index}";
            sort-by-number = true;
          };
          "sway/window" = {
            max-length = 50;
          };
          "sway/mode" = {
          };
          privacy = {
            icon-size = 12;
            modules = [
              { type = "screenshare"; }
              { type = "audio-in"; }
            ];
          };
          backlight = {
            format = "";
            format-alt = "{percent}% ";
            format-alt-click = "click-right";
            tooltip-format = "{percent}%";
            scroll-step = 5;
          };
          "custom/memory" = {
            exec = lib.getExe memoryStatus;
            return-type = "json";
            interval = 10;
            format-alt = "{alt}";
            format-alt-click = "click-right";
            on-click = popup (lib.getExe config.programs.btop.package);
          };
          clock = {
            format = "{:%H:%M}";
            format-alt = "{:%a %d %b %H:%M}";
            format-alt-click = "click-right";
            # The calendar tooltip goes blank for good after hovering another
            # bar's tooltip (Alexays/Waybar#5508), so it opens on click instead.
            tooltip = false;
            on-click = lib.getExe pkgs.gsimplecal;
          };
          cpu = {
            interval = 3;
            format = "";
            format-warning = "{usage}% ";
            format-critical = "{usage}% ";
            format-alt = "{usage}% ";
            format-alt-click = "click-right";
            on-click = popup (lib.getExe config.programs.btop.package);
            states = {
              warning = 75;
              critical = 90;
            };
          };
          network = {
            format-wifi = "";
            format-ethernet = "";
            format-disconnected = "offline ";
            format-alt = "{essid} {ipaddr}";
            format-alt-click = "click-right";
            tooltip-format = "{ifname} {ipaddr}";
            tooltip-format-wifi = "{essid} {signalStrength}%\n{ifname} {ipaddr}";
            # From sway's PATH, as NetworkManager comes from the system.
            on-click = popup "nmtui";
          };
          battery = {
            format = "{icon}";
            format-warning = "{capacity}% {icon}";
            format-critical = "{capacity}% {icon}";
            format-alt = "{capacity}% {icon}";
            format-alt-click = "click-right";
            format-icons = {
              charging = [ "" ];
              default = [
                ""
                ""
                ""
                ""
                ""
              ];
            };
            states = {
              warning = 20;
              critical = 10;
            };
          };
          "custom/dnd" = {
            exec = "${dndStatus}";
            return-type = "json";
            interval = 5;
            on-click = "${dunstctl} set-paused toggle";
          };
          "custom/oom" = {
            exec = lib.getExe oomStatus;
            return-type = "json";
            interval = 10;
            escape = true;
            signal = 9;
            # Waybar re-runs exec while the click handler is still in flight,
            # so the handler signals once the dismissal is written. $PPID is
            # waybar, which forks the handler's shell directly.
            exec-on-event = false;
            on-click = "${lib.getExe oomStatus} ack && kill -RTMIN+9 $PPID";
          };
        };
      };
      style = ''
        /* Modified from
          https://github.com/Pipshag/dotfiles_gruvbox/blob/master/.config/waybar/style.css
        */
        @import url("file://${config.theme.current}/waybar.css");

        * {
            border: none;
            border-radius: 0px;
            min-height: 0;
        }

        #waybar {
            background: @bg;
            color: @fg;
            font-family: ${
              lib.concatMapStringsSep ", " (name: ''"${name}"'') (
                [ pkgs.rice.font.monospace.name ] ++ pkgs.rice.font.icons.names
              )
            };
            font-size: ${toString pkgs.rice.font.monospace.size}pt;
            font-weight: 600;
        }

        #clock,
        #mode,
        #workspaces button.focused,
        .warning,
        .critical,
        #pulseaudio.muted,
        #custom-dnd.paused,
        #network.disconnected {
            font-weight: bold;
        }

        #status, #audio, #system, #net, #media, #window {
            margin: 0 8px;
        }

        #mpris.icon {
            padding: 0 6px;
        }

        #mpris.text {
            padding-right: 6px;
        }

        #mpris.text.paused {
            font-style: italic;
        }

        #mode, #privacy, #custom-dnd, #clock, #pulseaudio, #wireplumber,
        #backlight, #cpu, #custom-memory, #custom-oom, #network, #battery {
            border-radius: 4px;
            margin: 2px;
            padding: 0 6px;
        }

        @keyframes blink-critical {
            to {
                background: @critical;
                color: @bg;
            }
        }

        #cpu.critical,
        #custom-memory.critical,
        #custom-oom,
        #battery.critical,
        #pulseaudio.muted {
            color: @critical;
        }

        #custom-memory.critical,
        #battery.critical:not(.charging) {
            animation: blink-critical 2s linear infinite alternate;
        }

        #cpu.warning,
        #custom-memory.warning,
        #battery.warning:not(.charging),
        #network.disconnected,
        #custom-dnd.paused,
        #mode {
            background: @warning;
            color: @bg;
        }

        #workspaces button {
          background: @bg;
          color: @fg;
          padding: 0 6px;
        }

        #workspaces button.focused {
          background: @focus;
          color: @bg;
        }

        #workspaces button.urgent {
          background: @critical;
          color: @bg;
        }
      '';

      systemd = {
        enable = true;
      };
    };
  };

  xdg.configFile."gsimplecal/config".text = ''
    show_week_numbers = 1
  '';

  theme = {
    files."waybar.css" =
      { palette, ... }:
      ''
        @define-color bg ${palette.background};
        @define-color fg ${palette.foreground};
        @define-color critical ${palette.normal.red};
        @define-color warning ${palette.normal.yellow};
        @define-color focus ${palette.normal.green};
      '';
    onSwitch = ''
      ${config.systemd.user.systemctlPath} --user try-reload-or-restart waybar.service
    '';
  };
}
