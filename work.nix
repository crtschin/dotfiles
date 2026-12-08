{
  config,
  pkgs,
  inputs,
  system,
  ...
}:
let
  monitor-heap = pkgs.writeShellApplication {
    name = "monitor-heap";
    # hp2ps ships with GHC, so it comes from the project's toolchain on PATH
    # rather than a second GHC here.
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gv
    ];
    text = builtins.readFile ./home/modules/scripts/monitor-heap.sh;
  };
in
{
  imports = [
    ./common.nix
    ./home/modules/nixgl.nix
    inputs.private.workModule
  ];

  dotfiles.ghcCoreTools.enable = true;

  # genericLinux sources this package's nix.sh, so the same one goes on PATH.
  nix.package = inputs.nix.packages.${system}.default;

  nix.gc = {
    automatic = true;
    options = "--delete-older-than 14d";
  };

  programs.git = {
    settings.user = {
      name = "Curtis Chin Jen Sem";
    };
    signing.key = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
  };

  targets.genericLinux = {
    enable = true;
    gpu = {
      enable = false;
    };
  };

  home = {
    packages = with pkgs; [
      config.nix.package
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

  programs = {
    fish = {
      shellInitLast = ''
        begin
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
