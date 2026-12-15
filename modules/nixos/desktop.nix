{
  inputs,
  pkgs,
  unstable,
  ...
}:

{
  imports = [ inputs.niri.nixosModules.binary-cache ];

  programs.appimage.enable = true;
  programs.appimage.binfmt = true;

  programs.steam.enable = true;

  programs.niri.enable = true;
  programs.niri.package = pkgs.niri-unstable;
  # This Niri revision doesn't implement GNOME's shortcut provider. Advertising
  # it makes Hex fail BindShortcuts instead of accepting compositor commands.
  xdg.portal.config.niri."org.freedesktop.impl.portal.GlobalShortcuts" = "none";

  nixpkgs.overlays = [ inputs.niri.overlays.niri ];

  # Battery information provider used by DankMaterialShell.
  services.upower.enable = true;

  # Lets the DMS dankscale plugin run tailscale up/down, exit nodes etc. without root.
  services.tailscale.extraSetFlags = [ "--operator=j4n-r" ];

  # Long-lived access token for the DMS homeAssistantMonitor plugin.
  sops.secrets."home-assistant-token" = {
    sopsFile = ../../secrets/home-assistant.yaml;
    mode = "0400";
    owner = "j4n-r";
  };

  # API token for the local DMS togglTrack plugin.
  sops.secrets."toggl-api-token" = {
    sopsFile = ../../secrets/toggl.yaml;
    mode = "0400";
    owner = "j4n-r";
  };

  programs.wireshark = {
    enable = true;
    package = pkgs.wireshark;
    dumpcap.enable = true;
    usbmon.enable = true;
  };

  services.flatpak.enable = true;

  programs.dux-files.enable = true;
  services.gvfs.enable = true;
  xdg.mime.defaultApplications = {
    "inode/directory" = "dev.duxlabs.files.desktop";
    "text/markdown" = "dev.duxlabs.edit.desktop";
    "text/x-markdown" = "dev.duxlabs.edit.desktop";
  };

  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  environment.sessionVariables.EDITOR = "nvim";
  environment.sessionVariables.VISUAL = "nvim";

  programs.obs-studio = {
    enable = true;
    enableVirtualCamera = true;
    plugins = [
      pkgs.obs-studio-plugins.droidcam-obs
    ];
  };
  programs.droidcam.enable = true;

  environment.systemPackages = [
    pkgs.networkmanagerapplet
    pkgs.xwayland-satellite
    pkgs.wl-clipboard
    pkgs.libnotify
    (pkgs.callPackage ./dux-edit.nix {
      duxQtBase = (inputs.dank-greeter.lib.buildGreeterPkgs pkgs).dux-qt-base;
    })

    pkgs.remmina
    unstable.bitwarden-desktop
    unstable.protonmail-desktop
    unstable.proton-vpn
    pkgs.stirling-pdf-desktop
    pkgs.obsidian
    unstable.zotero

    pkgs.spotify
    pkgs.vlc
    pkgs.mcpelauncher-ui-qt
    unstable.herdr-desktop
  ];
}
