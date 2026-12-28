# nixpkgs-unstable packages antigravity-hub, the "Antigravity App" from
# https://antigravity.google/download, but pins an older release. Its download
# URL embeds a build id next to the version, so the override sets both and
# replaces the source; the rest of the nixpkgs recipe is reused unchanged.
final: prev:
let
  version = "2.43.1";
  buildId = "4643048328658944";

  sources = {
    x86_64-linux = {
      platform = "linux-x64";
      hash = "sha256-Ku1ZvFvoxQ32s7dQC6ebhz3M132AhgbofOVPGXHM5Eo=";
    };
  };

  source =
    sources.${prev.stdenv.hostPlatform.system}
      or (throw "antigravity-hub: unsupported system ${prev.stdenv.hostPlatform.system}");
in
{
  antigravity-hub = prev.antigravity-hub.overrideAttrs (oldAttrs: {
    inherit version;

    src = prev.fetchurl {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-hub/${version}-${buildId}/${source.platform}/Antigravity.tar.gz";
      inherit (source) hash;
    };

    # 2.43.1 renamed the main executable from antigravity to antigravity-app
    postFixup =
      builtins.replaceStrings
        [ "$out/share/antigravity/antigravity " ]
        [ "$out/share/antigravity/antigravity-app " ]
        oldAttrs.postFixup;

    # buildId feeds the source URL, so it must match the version above; the
    # updateScript and other passthru entries come from nixpkgs
    passthru = oldAttrs.passthru // {
      inherit buildId;
    };

    # only x86_64-linux has a verified hash for this release
    meta = oldAttrs.meta // {
      platforms = [
        "x86_64-linux"
      ];
    };
  });
}
