{ inputs, pkgs, ... }:

let
  paseoPkgs = inputs.paseo.packages.${pkgs.stdenv.hostPlatform.system};
  # On <15 GiB RAM machines (like j4n-r-hmb's 14 GiB), Node defaults to a 2 GiB
  # V8 heap, which OOMs `tsc` in @getpaseo/server. Match desktop-package.nix's 4 GiB cap.
  paseo = paseoPkgs.default.overrideAttrs (old: {
    env = (old.env or { }) // {
      NODE_OPTIONS = "--max-old-space-size=4096";
    };
  });
in
{
  home.packages = [
    paseo
    paseoPkgs.desktop
  ];
}
