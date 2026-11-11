{ config, ... }:
{
  services = {
    home-manager = {
      autoUpgrade = {
        enable = false;
        flakeDir = "${config.home.homeDirectory}/personal/dotfiles";
        frequency = "weekly";
        useFlake = true;
        preSwitchCommands = [ "nix flake update" ];
      };
      autoExpire = {
        enable = true;
        store = {
          cleanup = true;
        };
      };
    };
  };

  # Fedora's oomd default for user slices only acts after 80% for 20s, by
  # which point the desktop has been frozen long enough to force a hard reset.
  xdg.configFile."systemd/user/app.slice.d/50-oomd.conf".text = ''
    [Slice]
    ManagedOOMMemoryPressure=kill
    ManagedOOMMemoryPressureLimit=40%
    ManagedOOMMemoryPressureDurationSec=5s
  '';
}
