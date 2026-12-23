{ ... }: {
  networking = {
    hostName = "";
    useDHCP = false;
    resolvconf.enable = false;
  };

  systemd.network.enable = true;

  services.resolved.enable = true;

  services.openssh.enable = false;
  services.tailscale = {
    enable = true;
    disableTaildrop = true;
    disableUpstreamLogging = true;
    extraSetFlags = [
      "--ssh"
      "--accept-dns=false"
    ];
  };
  systemd.services.tailscaled.environment.GOGC = "10";

}
