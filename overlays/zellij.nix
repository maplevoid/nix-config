# nixpkgs-unstable packages zellij 0.45.1, but zellij-mcp-server needs the
# `zellij events` command that landed in 0.46.1. The wrapper has no build
# attributes of its own, so swap its unwrapped input for a newer build.
final: prev:
let
  version = "0.46.1";

  src = prev.fetchFromGitHub {
    owner = "zellij-org";
    repo = "zellij";
    tag = "v${version}";
    hash = "sha256-sLH3ox4DY6JkrQAaI8IxnA7or1458gF4nEKBuPuQPI8=";
  };

  zellij-unwrapped = prev.zellij-unwrapped.overrideAttrs (oldAttrs: {
    inherit version src;

    # 0.46.1 pulls aws-lc-sys through rustls, and nixpkgs' cargo hook exports
    # AWS_LC_SYS_USE_SYSTEM=1, which fails without a system AWS-LC to link.
    buildInputs = [ prev.aws-lc ] ++ oldAttrs.buildInputs;

    # buildRustPackage reads the vendor hash from its own arguments, so
    # overrideAttrs alone would keep cargoDeps on the old source
    cargoDeps = prev.rustPlatform.fetchCargoVendor {
      name = "zellij-unwrapped-${version}";
      inherit version src;
      hash = "sha256-qkXg4Vt+x3r1zka5htPtlO28B6bh+oiKGsinCdBASFA=";
    };
  });
in
{
  zellij = prev.zellij.override { inherit zellij-unwrapped; };
}
