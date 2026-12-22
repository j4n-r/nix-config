{ inputs, pkgs, ... }:

let
  helium = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  # The Pi that runs on j4n-r-hmb (hosts/j4n-r-hmb/pi-roam.nix), in a Helium app window over
  # Tailscale. Port 8799 is published there with `tailscale serve`; hmb has to be on.
  xdg.desktopEntries.pi-roam = {
    name = "Pi Roam";
    exec = "${pkgs.lib.getExe helium} --app=https://j4n-r-hmb.tailb752b2.ts.net:8799/";
    icon = ../../icons/pi-roam.png;
    terminal = false;
    categories = [ "Development" ];
  };
}
