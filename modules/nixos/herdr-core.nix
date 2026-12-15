{ unstable, ... }:

let
  herdr-core = unstable.herdr-core;
in
{
  # `hc` outside Herdr's own terminals (herdr-app only puts it on PATH there).
  environment.systemPackages = [ herdr-core ];

  # Wake the herdr-core server at boot so kept terminals recover without
  # opening herdr-app first. `hc server status` starts a stopped core the same
  # way any other hc command does: hc runs `herdr-core serve` in its own
  # transient user unit and reads the environment from a login shell, so this
  # unit only triggers the start and then exits. With user lingering (set per
  # host) the default target starts at boot, before desktop login.
  systemd.user.services.herdr-core = {
    description = "Start the herdr-core server";
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = "%h";
      ExecStart = "${herdr-core}/bin/hc server status";
    };
  };
}
