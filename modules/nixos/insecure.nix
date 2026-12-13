{ pkgs, ... }:
{
  nixpkgs.config = {
    permittedInsecurePackages = [
    ];
  };

  environment.systemPackages = with pkgs; [
  ];
}
