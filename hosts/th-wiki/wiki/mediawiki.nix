{
  stdenvNoCC,
  lib,
  # base package to modify
  mediawiki,

  # tools
  symlinkJoin,
  diffutils,
  imagemagick,

  # for extensions
  php,
  fetchFromGitHub,
}:
let
  # stuff added to path at runtime
  toolsPath = symlinkJoin {
    name = "mediawiki-path";
    paths = [
      diffutils
      imagemagick
    ];
  };

  # Attribute set of paths whose content is copied to the {file}`skins`
  # subdirectory of the MediaWiki installation in addition to the default skins.
  # types.attrsOf types.path
  skins = {
    MonoBook = "${mediawiki}/share/mediawiki/skins/MonoBook";
    Timeless = "${mediawiki}/share/mediawiki/skins/Timeless";
    Vector = "${mediawiki}/share/mediawiki/skins/Vector";
  };

  # Attribute set of paths whose content is copied to the {file}`extensions`
  # subdirectory of the MediaWiki installation and enabled in configuration.
  # Use `null` instead of path to enable extensions that are part of MediaWiki.
  extensions =
    let
      extensionsTargetVersion = "1.46";
      wsoAuth = php.buildComposerProject2 {
        pname = "WSOAuth";
        version = "9.0.1";

        src = fetchFromGitHub {
          owner = "wikimedia";
          repo = "mediawiki-extensions-WSOAuth";
          rev = "63da4d1e21cec7d9af97e3a0b38717525b9fd3d3";
          hash = "sha256-d0j+TZEht3S92uFffF+2k4DtcSvJKAGrUs6pCJrSdZU=";
        };

        patches = [
          ./wsoauth/discord-auth.patch
        ];

        # Generated with `composer update --no-install --no-dev`
        # in a local clone of the repo with the Discord patch applied
        composerLock = ./wsoauth/wsoauth-composer.lock;

        # manually test validation with `composer validate`
        # it doesn't like the missing name and description fields
        composerStrictValidation = false;

        vendorHash = "sha256-P3zSnZdTM1eaFGAXUlv6IMsVEEXVA+E+mssj4O2CqeU=";
      };
    in
    lib.trivial.throwIfNot ((lib.versions.majorMinor mediawiki.version) == extensionsTargetVersion)
      "Extensions were resolved for ${extensionsTargetVersion} but Mediawiki is at ${mediawiki.version}"
      {
        VisualEditor = null;
        # TODO: Enable for template parameters
        # https://www.mediawiki.org/wiki/Extension:TemplateData
        TemplateData = null;
        # TODO: update extensions
        PluggableAuth = fetchFromGitHub {
          owner = "wikimedia";
          repo = "mediawiki-extensions-PluggableAuth";
          rev = "1224083a4ecb8f12b9198921f6dc5a09acaa494c";
          hash = "sha256-lxMnJzr2nwrFXH8ITBbu1pE4kcNjKOSD4FUucscki8o=";
        };
        UserMerge = fetchFromGitHub {
          owner = "wikimedia";
          repo = "mediawiki-extensions-UserMerge";
          rev = "2724d201ad5ed708aa88bcee26865f94394f58dd";
          hash = "sha256-O6wQ97qAzVwpoI7PGG5XdZnRIRUVnSdM25r1ir3opo8=";
        };
        # composer.lock added in patch
        # generated with `composer update --no-dev` using nixpkgs#php83Packages.composer
        WSOAuth = "${wsoAuth}/share/php/WSOAuth";
      };
  icon = ./bee.svg;
in
stdenvNoCC.mkDerivation rec {
  pname = "mediawiki-full";
  inherit (src) version;

  src = mediawiki;

  __structuredAttrs = true;
  inherit skins extensions;

  installPhase = ''
    mkdir -p $out
    cp -r * $out/

    substituteInPlace $out/share/mediawiki/includes/config-schema.php \
      --replace-fail "/usr/bin/" "${toolsPath}/bin/" \
      --replace-fail "\$path/" "${toolsPath}/bin/"

    # add custom icon
    rm -rf $out/share/mediawiki/resources/assets/icon.svg
    ln -s ${icon} $out/share/mediawiki/resources/assets/icon.svg

    # try removing directories before symlinking to allow overwriting any builtin extension or skin
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (k: v: ''
        rm -rf $out/share/mediawiki/skins/${k}
        ln -s ${v} $out/share/mediawiki/skins/${k}
      '') skins
    )}

    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (k: v: ''
        rm -rf $out/share/mediawiki/extensions/${k}
        ln -s ${
          if v != null then v else "$src/share/mediawiki/extensions/${k}"
        } $out/share/mediawiki/extensions/${k}
      '') extensions
    )}
  '';
}
