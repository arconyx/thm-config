{
  pkgs,
  ...
}:
{
  # Use Lix
  nix.package = pkgs.lixPackageSets.latest.lix;

  nix.settings = {
    auto-optimise-store = true;
    experimental-features = [
      "nix-command"
      "flakes"
      "coerce-integers"
    ];
    use-xdg-base-directories = true;
    # This doesn't support a nice units suffix :(
    #        = 1GB
    #          KB     MB     GB
    min-free = 1024 * 1024 * 1024;
  };

  # Perform garbage collection to maintain low disk usage
  nix.gc = {
    automatic = true;
    dates = "weekly";
    persistent = true;
    options = "--delete-older-than 7d";
  };
}
