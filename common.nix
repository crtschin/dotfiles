{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./home/nixpkgs.nix
    ./home/shell.nix
    ./home/services.nix
    ./home/modules/dunst.nix
    ./home/modules/fish.nix
    ./home/modules/scripts.nix
    ./home/modules/ghostty.nix
    ./home/modules/git.nix
    ./home/modules/haskell.nix
    ./home/modules/helix.nix
    ./home/modules/kanshi.nix
    ./home/modules/chat.nix
    ./home/modules/kitty.nix
    ./home/modules/starship.nix
    ./home/modules/sway.nix
    ./home/modules/theme.nix
    ./home/modules/vim.nix
    ./home/modules/waybar.nix
  ];

  systemd.user.startServices = "sd-switch";

  home = {
    username = "crtschin";
    homeDirectory = "/home/${config.home.username}";
    # The Home Manager release this configuration is compatible with. Leave it
    # when updating Home Manager, see the release notes for what it changes.
    stateVersion = "21.05";
    sessionVariables = {
      XDG_SESSION_TYPE = "wayland";
      # A store path here outlives a switch in shells that sourced it, and
      # that bat then rejects the cache the new bat built.
      PAGER = "bat -S";
      MANPAGER = "bat -S -l man";
      RUST_SRC_PATH = "${pkgs.rust.packages.stable.rustPlatform.rustLibSrc}";
      NIXPKGS_ALLOW_INSECURE = 1;
      GTK_USE_PORTAL = 1;
    };
    packages = with pkgs; [
      # Sound
      pavucontrol
      playerctl

      # Utils
      fd
      jq
      fx
      ripgrep
      xclip
      p7zip
      hivemind
      process-compose
      jump
      bluetui
      jujutsu
      devenv
      glow
      mdfried

      # Git
      git-absorb
      difftastic
      mergiraf

      # System
      ncdu
      dust
      fastfetch
      brightnessctl

      # File Manager
      yazi

      # Debugging
      # bpftrace
      xxd

      # Benchmarking
      hyperfine

      # DNS
      dig
      just

      # nix
      nixd
      niv
      nixfmt
      any-nix-shell
      cachix
      nix-tree
      nix-diff
      nvd
      nix-output-monitor

      ffmpeg
      gimp
      imagemagick
      mupdf
      qrencode

      # Programs
      vscode
      spotify
      scli
      signal-cli

      # Customization
      dejavu_fonts
      fira-code
      source-code-pro

      # Keyboard
      via
      vial
      qmk
      ttyper

      # papirus-icon-theme
      gruvbox-dark-gtk
      gruvbox-dark-icons-gtk
      pkgs.rice.font.normal.package
      pkgs.rice.font.monospace.package
      pkgs.rice.font.icons.package

      # Fun
      fortune
    ];
  };

  fonts.fontconfig = {
    enable = true;
    antialiasing = true;
    hinting = "slight";
    subpixelRendering = "rgb";
  };

  # No gtk.theme or gtk.colorScheme. Activation writes them to dconf, undoing
  # the active mode.
  gtk = {
    enable = true;
    font = {
      package = pkgs.rice.font.normal.package;
      name = pkgs.rice.font.normal.name;
      size = pkgs.rice.font.normal.size;
    };
    iconTheme = {
      name = "gruvbox-dark";
      package = pkgs.gruvbox-dark-icons-gtk;
    };
  };

  theme.onSwitch = ''
    case "$mode" in
      light) gtk_theme=Adwaita ;;
      *) gtk_theme=gruvbox-dark ;;
    esac
    ${lib.getExe pkgs.dconf} write /org/gnome/desktop/interface/gtk-theme "'$gtk_theme'"
  '';

  xdg = {
    enable = true;
    mime.enable = true;
    systemDirs.data = [
      # "/usr/share"
      # "/usr/local/share"
    ];
    portal = {
      enable = true;
      config = {
        sway = {
          default = [ "gtk" ];
          "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
          "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
          # No Secret entry. Nothing installed here provides that interface, and
          # naming a missing backend makes the portal fail the request instead of
          # reporting the interface as absent, which clients handle by falling back.
          # kwallet is the only local implementation and it needs kwalletd running.
          # gtk's Inhibit only handles idle. Anything else errors out.
          # https://github.com/flatpak/xdg-desktop-portal-gtk/issues/465
          "org.freedesktop.impl.portal.Inhibit" = [ "none" ];
        };
      };
      extraPortals = with pkgs; [
        xdg-desktop-portal-gtk
        xdg-desktop-portal-wlr
      ];
    };
  };

  programs = {
    home-manager = {
      enable = true;
    };

    brave = {
      enable = true;
      # https://chromium.googlesource.com/chromium/src/+/refs/heads/main/docs/gpu/vaapi.md
      commandLineArgs = [
        "--use-gl=angle"
        "--use-angle=gl"
        "--ignore-gpu-blocklist"
        "--enable-features=VaapiVideoDecodeLinuxGL,VaapiVideoEncoder"
      ];
    };

    btop = {
      enable = true;
      settings = {
        color_theme = "TTY";
        theme_background = true;
        truecolor = true;
        vim_keys = true;
      };
    };

    firefox = {
      enable = true;
      # TODO: Change this to
      # configPath = "${config.xdg.configHome}/mozilla/firefox";
      configPath = ".mozilla/firefox";
    };

    jjui = {
      enable = true;
    };

    jqp = {
      enable = true;
      settings = {
        theme = "gruvbox";
      };
    };

    lazydocker = {
      enable = true;
    };

    lazyworktree = {
      enable = true;
    };

    lazygit = {
      enable = true;
    };

    lazysql = {
      enable = true;
    };

    man = {
      enable = true;
    };

    nix-search-tv = {
      enable = true;
    };

    sioyek = {
      enable = true;
    };

    swappy = {
      enable = true;
    };

  };

  services = {
    flameshot = {
      enable = true;
      package = pkgs.flameshot.override { enableWlrSupport = true; };
    };
    playerctld = {
      enable = true;
    };
  };
}
