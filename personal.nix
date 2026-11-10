{
  config,
  pkgs,
  lib,
  inputs,
  email,
  ...
}:
{
  imports = [
    ./common.nix
  ];

  programs.git = {
    settings.user = {
      name = "crtschin";
      inherit email;
    };
    signing.key = "/home/crtschin/.ssh/id_rsa.pub";
  };

  home = {
    packages = with pkgs; [
      pciutils
      iotop
      pv
      unzip
      time

      devenv
      git
      htop
      curl
      feh
      file
      wget
      gcc
      python3
    ];
  };

  services = {
    ssh-agent.enable = true;
    # gnome-keyring.enable = true;
    udiskie.enable = true;
  };

  programs = {
    fish = {
      shellInit = ''
        begin
          set fish_greeting
          set __done_notify_sound 1
        end
      '';
    };
  };
}
