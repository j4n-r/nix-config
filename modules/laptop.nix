{ inputs, pkgs, ... }:
{
  imports = [
    ./base.nix
    ./dev.nix
    ./nixos/desktop.nix
    ./nixos/git-signing.nix
    ./nixos/github-ssh.nix
    ./nixos/herdr-core.nix
    inputs.nix-private.nixosModules.arrivo-grafana-mcp
    ./nixos/base.nix
    ./nixos/ai.nix
    inputs.dux-greeter.nixosModules.default
    inputs.dux-files.nixosModules.default
    inputs.dux-edit.nixosModules.default
    inputs.dux-calendar.nixosModules.default
  ];

  _module.args.unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
    config.permittedInsecurePackages = [ "firefox-esr-140-bin-unwrapped-140.17.0esr" ];
  };

  nixpkgs.overlays = [
    inputs.emacs-overlay.overlays.default
    inputs.zig-overlay.overlays.default
    inputs.roc-overlay.overlays.default
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    users.j4n-r = {
      imports = [
        ../home/linux
        ../home/base
      ];
      home.stateVersion = "24.11";
    };
    sharedModules = [
      inputs.dms.homeModules.dank-material-shell
      inputs.dms-plugin-registry.nixosModules.default
      inputs.dms.homeModules.niri
      inputs.dux-search.homeModules.dsearch
      inputs.niri.homeModules.niri
    ];
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024;
    }
  ];
  powerManagement.enable = true;
  # Wi-Fi power saving adds up to 100 ms to a round trip when little is sent, such as single keys
  # typed into a remote terminal.
  networking.networkmanager.wifi.powersave = false;
  services.power-profiles-daemon.enable = true;
  services.fwupd.enable = true;
  services.printing.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
  virtualisation.docker.enable = true;
  hardware.i2c.enable = true;
  hardware.graphics = {
    enable = true;
    extraPackages = [ pkgs.mesa ];
  };
  services.xserver.xkb.layout = "us";
  programs.dms-greeter = {
    enable = true;
    compositor.name = "niri";
    configHome = "/home/j4n-r";
  };

  users.users.j4n-r = {
    isNormalUser = true;
    description = "Jan Rueggeberg";
    extraGroups = [
      "networkmanager"
      "wheel"
      "i2c"
      "docker"
      "wireshark"
      "dialout"
    ];
  };
  environment.sessionVariables.SSH_AUTH_SOCK = "$HOME/.bitwarden-ssh-agent.sock";
  # programs.niri enables gnome-keyring, which enables gcr-ssh-agent by default
  # and overwrites SSH_AUTH_SOCK in systemd's user environment with %t/gcr/ssh.
  services.gnome.gcr-ssh-agent.enable = false;
  system.stateVersion = "24.11";
}
