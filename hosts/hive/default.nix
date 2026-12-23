{ ... }:

{
  imports = [
    ./../common.nix

    ./../../home/ilphaonar.nix

    ./hardware-configuration.nix
    ./networking.nix
    ./minecraft
  ];

  arcworks.server.enable = true;

  arcworks.users.fishynz = {
    enable = true;
    description = "fishynz";
  };

  networking.hostName = "hive"; # Define your hostname.

  system.autoUpgrade = {
    enable = true;
    flake = "github:arconyx/thm-config";
    dates = "02:00";
    fixedRandomDelay = true;
    randomizedDelaySec = "3h";
    operation = "switch";
    # I worry it won't come back up but this will apply kernel fixes as needed
    allowReboot = true;
  };

  services.harmonia.cache = {
    enable = true;
    signKeyPaths = [ "/etc/harmonia/harmonia.secret" ];
    settings = {
      bind = "http://unix:/run/harmonia/socket";
    };
  };

  services.tailscale.serve = {
    enable = true;
    services.nix-cache-thm.endpoints."tcp:80" = "unix:/run/harmonia/socket";
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "24.11"; # Did you read the comment?
  home-manager.sharedModules = [ { home.stateVersion = "25.05"; } ];
}
