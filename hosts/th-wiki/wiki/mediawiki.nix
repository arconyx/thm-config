{
  stdenvNoCC,
  lib,
  # base package to modify
  mediawiki,
  lndir,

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
    name = "mediawiki-external-tools";
    paths = [
      diffutils
      imagemagick
    ];
  };

  # Attribute set of paths whose content is copied to the {file}`skins`
  # subdirectory of the MediaWiki installation in addition to the default skins.
  # types.attrsOf types.nullOr types.path
  skins = {
    MonoBook = null;
    Timeless = null;
    Vector = null;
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
          rev = "948e14304d52f8bc8d50269d8a98f5cb8c6915b0";
          hash = "sha256-Ff4lXm5m1VIxiUwFDBuMUFiINSb6srDCdALtnYJOPfc=";
        };

        patches = [
          ./wsoauth/discord-auth.patch
        ];

        # Generated with `composer update --no-install --no-dev`
        # in a local clone of the repo with the Discord patch applied
        # Don't forget to copy the file into the repo - it isn't
        # included in the patch!
        composerLock = ./wsoauth/wsoauth-composer.lock;

        # manually test validation with `composer validate`
        # it doesn't like the missing name and description fields
        composerStrictValidation = false;

        vendorHash = "sha256-EabIZBApaKAMK/aTel7GuITlPOngnuf643ObGCyTUVM=";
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
          name = "PluggableAuth";
          owner = "wikimedia";
          repo = "mediawiki-extensions-PluggableAuth";
          rev = "db5d47ca22a85eac795ee11791cbdf5a7922c0bf";
          hash = "sha256-5+rGdIPLnooOJ2HZ7XnUpr2Ejfjuxw93h7U0Xc1OAVY=";
        };
        UserMerge = fetchFromGitHub {
          name = "UserMerge";
          owner = "wikimedia";
          repo = "mediawiki-extensions-UserMerge";
          rev = "7bbaf029db877616199cae0c5bdc9279973ad9dd";
          hash = "sha256-4sEGJ9IdLRvPLieuVypGPlSHX8ekNh9iH2dRAk7wEd0=";
        };
        # composer.lock added in patch
        # generated with `composer update --no-dev` using nixpkgs#php83Packages.composer
        WSOAuth = "${wsoAuth}/share/php/WSOAuth";
      };
  icon = ./bee.svg;
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "mediawiki-full";
  inherit (finalAttrs.src) version;

  src = mediawiki;

  __structuredAttrs = true;
  inherit skins extensions;

  nativeBuildInputs = [ lndir ];

  installPhase = ''
    mkdir -p $out
    lndir -silent $src $out/

    rm $out/share/mediawiki/includes/config-schema.php
    cp $src/share/mediawiki/includes/config-schema.php $out/share/mediawiki/includes/config-schema.php
    substituteInPlace $out/share/mediawiki/includes/config-schema.php \
      --replace-fail "/usr/bin/" "${toolsPath}/bin/" \
      --replace-fail "\$path/" "${toolsPath}/bin/"

    # add custom icon
    rm -rf $out/share/mediawiki/resources/assets/icon.svg
    ln -s ${icon} $out/share/mediawiki/resources/assets/icon.svg

    # Try removing directories before copying to allow overwriting any builtin
    # extension or skin.
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (k: v: ''
        rm -rf $out/share/mediawiki/skins/${k}
        ln -s ${
          if v != null then v else "$src/share/mediawiki/skins/${k}"
        } "$out/share/mediawiki/skins/${k}"
      '') skins
    )}

    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (k: v: ''
        rm -rf $out/share/mediawiki/extensions/${k}
        ln -s ${
          if v != null then v else "$src/share/mediawiki/extensions/${k}"
        } "$out/share/mediawiki/extensions/${k}"
      '') extensions
    )}
  '';
})
