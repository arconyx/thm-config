{
  lib,
  pkgs,
  ...
}:
{
  # Use Lix
  nix.package = pkgs.lixPackageSets.latest.lix;

  nix.buildLogRetention = "7d";
  nix.registry = lib.mkForce { };

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [
      "nix-command"
      "flakes"
      "coerce-integers"
      "cgroups"
    ];
    use-cgroups = true;
    use-xdg-base-directories = true;
    # This doesn't support a nice units suffix :(
    #        = 1GB
    #          KB     MB     GB
    min-free = 1024 * 1024 * 1024;

    substituters = [ "http://nix-cache-thm.tail564508.ts.net" ];
    trusted-public-keys = [
      "nix-cache-thm.tail564508.ts.net:+P9LawQfetAIT1EqN9o4UdJcA9LcgrepJqBgtmtwkZo="
    ];
  };

  # Perform garbage collection to maintain low disk usage
  nix.gc = {
    automatic = true;
    dates = "weekly";
    persistent = true;
    options = "--delete-older-than 7d";
  };

  systemd.slices.system-lix = {
    overrideStrategy = "asDropIn";
    sliceConfig = {
      CPUQuota = "80%";
      MemoryHigh = "50%";
      MemoryMax = "85%";
    };
  };
}
