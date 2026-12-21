{
  imports = [ ./hardware-configuration.nix ];
  home-manager.users.j4n-r.imports = [
    ./home.nix
    ./opencode-rune.nix
    ./paseo.nix
    ./pi-roam.nix
  ];
  networking.hostName = "j4n-r-hmb";

  # Start background user services (Amp runner, OpenCode server) at boot without waiting for a login.
  users.users.j4n-r.linger = true;

  boot = {
    extraModprobeConfig = ''
      options btusb enable_autosuspend=0
    '';
    # Compressed RAM cache in front of the swapfile; the shrinker moves cold pages to disk.
    kernelParams = [
      "zswap.enabled=1"
      "zswap.shrinker_enabled=1"
    ];
  };

  services.udev.extraRules = ''
    # beekeeb Piantor Pro / Vial
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="beeb", ATTRS{idProduct}=="0002", MODE="0660", GROUP="users", TAG+="uaccess"

    # Beekeeb Toucan2 / ZMK Studio
    SUBSYSTEM=="tty", ATTRS{idVendor}=="1d50", ATTRS{idProduct}=="615e", MODE="0660", TAG+="uaccess"

    # The Realtek Bluetooth adapter drops BLE HID connections after autosuspend.
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="1358", ATTR{idProduct}=="c123", TEST=="power/control", ATTR{power/control}="on"
  '';

  # Keep the laptop awake when the lid is closed.
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  systemd.sleep.settings.Sleep = {
    AllowSuspend = "no";
    AllowHibernation = "no";
    AllowHybridSleep = "no";
    AllowSuspendThenHibernate = "no";
  };

  # Sunshine and the OpenCode server are reachable over Tailscale without opening ports on public Wi-Fi.
  networking.firewall.trustedInterfaces = [ "tailscale0" ];

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = false;
  };
}
