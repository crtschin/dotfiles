{
  lib,
  pkgs,
  inputs,
  ...
}:
{
  programs = {
    asciinema = {
      enable = true;
      settings = { };
    };

    autorandr = {
      enable = false;
    };

    bat = {
      enable = true;
      config = {
        theme-light = "GitHub";
        theme-dark = "gruvbox-dark";
      };
      themes = {
        gruvbox = {
          src = inputs.gruvbox-tmTheme;
          file = "gruvbox (Dark) (Soft).tmTheme";
        };
      };
    };

    broot = {
      enable = true;
      enableFishIntegration = true;
      settings = {
        modal = true;
        verbs = [
          {
            invocation = "edit";
            shortcut = "e";
            key = "enter";
            execution = "$EDITOR {file}";
            leave_broot = false;
            apply_to = "file";
          }
          {
            invocation = "preview";
            shortcut = "v";
            key = "enter";
            internal = "open_preview";
          }
        ];
        default_flags = "h";
        quit_on_last_cancel = true;
        preview_transformers = [
          {
            input_extensions = [ "pdf" ];
            output_extension = "png";
            mode = "image";
            command = [
              (lib.getExe' pkgs.mupdf "mutool")
              "draw"
              "-w"
              "1000"
              "-o"
              "{output-path}"
              "{input-path}"
            ];
          }
          {
            input_extensions = [ "json" ];
            output_extension = "json";
            mode = "text";
            command = [
              (lib.getExe pkgs.jq)
              "-C"
            ];
          }
          {
            input_extensions = [ "md" ];
            output_extension = "md";
            mode = "text";
            command = [
              (lib.getExe pkgs.glow)
            ];
          }
        ];
        enable_kitty_keyboard = true;
        imports = [
          {
            file = "skins/dark-gruvbox.hjson";
            luma = [
              "dark"
              "unknown"
            ];
          }
          {
            file = "skins/white.hjson";
            luma = "light";
          }
        ];
      };
    };

    direnv = {
      enable = true;
      nix-direnv = {
        enable = true;
      };
      config = {
        hide_env_diff = true;
      };
    };

    eza = {
      enable = true;
      enableFishIntegration = true;
    };

    gh = {
      enable = true;
      settings = {
        editor = "hx";
        git_protocol = "ssh";
        pager = "less";
      };
      gitCredentialHelper = {
        enable = true;
      };
      extensions = [
        pkgs.gh-dash
        pkgs.gh-eco
        pkgs.gh-stack
      ];
    };

    autojump = {
      enable = true;
    };

    fzf = {
      enable = true;
      # fzf.fish provides the fish bindings.
      enableFishIntegration = false;
    };
  };
}
