{
  config,
  pkgs,
  inputs,
  lib,
  email,
  ...
}:
{
  imports = [
    ./common.nix
    ./home/modules/nixgl.nix
    inputs.private.workModule
  ];

  dotfiles.ghcCoreTools.enable = true;

  programs.git = {
    settings.user = {
      name = "Curtis Chin Jen Sem";
      inherit email;
    };
    signing.key = "/home/crtschin/.ssh/id_ed25519.pub";
  };

  targets.genericLinux = {
    enable = true;
    gpu = {
      enable = false;
    };
  };

  home = {
    packages = with pkgs; [
      gv
      monitor-heap
      mermaid-cli
      # pgadmin4
      # solaar
      ltunify
      # netbird
      # netbird-ui

      docker
      docker-compose
      devenv
      actionlint

      graphviz
      gprof2dot

      kubectl
      rancher

      sqlite
      sqldiff
      # i3lock-color

      # Create .conf file in /etc/tmpfiles.d/ containing a symlink entry
      #     L+ /run/opengl-driver - - - - <nix-profile directory>
      #   Ensures drivers are symlinked nixos-style to make them accessible from
      #   nix-installed programs.
      mesa
      intel-media-driver

      # pkgs.haskellPackages.ghcprofview
      # pkgs.haskellPackages.hpview
    ];
  };

  services = {
  };

  programs = {
    fish = {
      shellInitLast = ''
        begin
          set fish_greeting
          set __done_notify_sound 1

          # Non-NixOS setting
          set --export NIX_PATH $NIX_PATH:$HOME/.nix-defexpr/channels
          set --export NIXPKGS_ALLOW_UNFREE 1
          set --export GIT_SSH "/usr/bin/ssh"

          . ${./.config/work.fish}
        end
      '';
    };
  };
}
