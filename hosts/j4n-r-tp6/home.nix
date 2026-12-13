{ ... }:

{
  home.username = "j4n-r";
  home.homeDirectory = "/home/j4n-r";

  imports = [
    ../../home/linux
    ../../home/base
  ];

  home.stateVersion = "24.11";
  programs.home-manager.enable = true;
}
