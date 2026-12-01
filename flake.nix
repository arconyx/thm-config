{
  description = "NixOS config for THM servers";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.05/nixexprs.tar.zst";
    nixpkgs-unstable.url = "https://channels.nixos.org/nixos-unstable-small/nixexprs.tar.zst";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    pre-commit-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    core = {
      url = "github:arconyx/core/26.05";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.pre-commit-hooks.follows = "pre-commit-hooks";
      inputs.home-manager.follows = "home-manager";
    };
    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    thm-modpack = {
      url = "github:arconyx/thm-modpack";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-github-actions = {
      url = "github:nix-community/nix-github-actions";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      core,
      pre-commit-hooks,
      nix-minecraft,
      thm-modpack,
      nix-github-actions,
      ...
    }:
    let
      revision = self.rev or self.dirtyRev or self.lastModifiedDate or "unknown";
      supportedSystems = [ "x86_64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;
      baseModules = [
        core.nixosModules.default
        {
          arcworks.revision = revision;
          _module.args = { inherit thm-modpack; };
        }
      ];
      pkgsForSystem = system: nixpkgs.legacyPackages.${system};
      unstablePkgsForSystem = system: nixpkgs-unstable.legacyPackages.${system};
    in
    {
      checks = forAllSystems (system: {
        pre-commit-check = pre-commit-hooks.lib.${system}.run {
          src = self;
          hooks = {
            deadnix = {
              enable = true;
              settings.noLambdaArg = true;
            };
            nixfmt.enable = true;
            shellcheck.enable = true;
            ripsecrets.enable = true;
          };
        };
      });

      devShells = forAllSystems (system: {
        default = (pkgsForSystem system).mkShell {
          inherit (self.checks.${system}.pre-commit-check) shellHook;
          buildInputs = self.checks.${system}.pre-commit-check.enabledPackages ++ [
            (pkgsForSystem system).packwiz
          ];
        };
      });

      formatter = forAllSystems (system: (pkgsForSystem system).nixfmt-tree);

      githubActions = nix-github-actions.lib.mkGithubMatrix { checks = self.packages; };

      nixosConfigurations.hive = nixpkgs.lib.nixosSystem {
        modules = baseModules ++ [
          ./hosts/hive
          nix-minecraft.nixosModules.minecraft-servers
          {
            nixpkgs.overlays = [ nix-minecraft.overlay ];
          }
        ];
      };

      nixosConfigurations.cloud = nixpkgs.lib.nixosSystem {
        modules = [ ./hosts/cloud.nix ];
      };

      nixosConfigurations.th-wiki = nixpkgs-unstable.lib.nixosSystem {
        modules = [ ./hosts/th-wiki ];
      };

      packages = forAllSystems (
        system:
        let
          pkgs = pkgsForSystem system;
          unstablePkgs = unstablePkgsForSystem system;
        in
        {
          nbted = pkgs.callPackage ./units/minecraft/nbted.nix { };
          forever-modpack = pkgs.callPackage ./hosts/hive/minecraft/servers/forever/modpack.nix {
            fetchPackwizModpack = nix-minecraft.legacyPackages.${system}.fetchPackwizModpack;
            # Enable to find new hash
            # hash = nixpkgs.lib.fakeHash;
          };
          mediawiki = unstablePkgs.callPackage ./hosts/th-wiki/wiki/mediawiki.nix {
            php = unstablePkgs.php83;
          };
        }
      );
    };
}
