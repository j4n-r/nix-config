{
  imports = [ ./hardware-configuration.nix ];
  home-manager.users.j4n-r.imports = [ ./pi-roam.nix ];
  networking.hostName = "j4n-r-tp6";

  # Start user services (herdr-core) at boot and keep them running without a login.
  users.users.j4n-r.linger = true;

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
}
