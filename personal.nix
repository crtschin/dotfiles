{
  config,
  pkgs,
  ...
}:
{
  imports = [
    ./common.nix
  ];

  programs.git = {
    settings.user = {
      name = "crtschin";
      email = "github@crtschin.nl";
    };
    signing.key = "${config.home.homeDirectory}/.ssh/id_rsa.pub";
  };

  home = {
    packages = with pkgs; [
      pciutils
      iotop
      pv
      unzip
      time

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
}
