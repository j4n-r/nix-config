{ inputs, pkgs, ... }:

let
  helium = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default;

  pi-roam = pkgs.callPackage ../../packages/pi-roam.nix { };
in
{
  home.packages = [ pi-roam ];

  # Pi Roam installed as a Helium web app on this laptop. Helium's own shortcut points at a
  # versioned store path. The window needs the Pi server below.
  xdg.desktopEntries.pi-roam = {
    name = "Pi Roam";
    exec = "${pkgs.lib.getExe helium} --profile-directory=Default --app-id=cbcgaecdjkneleadkpkekladjpnnkfpp";
    icon = "${pi-roam}/lib/pi-roam/node_modules/@earendil-works/pi-roam/src/web/public/icons/icon-512.png";
    terminal = false;
    categories = [ "Development" ];
    settings.StartupWMClass = "chrome-cbcgaecdjkneleadkpkekladjpnnkfpp-Default";
  };

  # The Pi server, started at desktop login so its terminals get the Wayland session (clipboard, niri).
  # Restart it with `systemctl --user restart pi-roam`, not `pi-roam restart`, which would move
  # the server out of this service into the terminal it is run from.
  systemd.user.services.pi-roam = {
    Unit = {
      Description = "Pi Roam server";
      After = [ "graphical-session.target" ];
      # A rebuild leaves the running server and its agents alone; restart it for a new version.
      X-SwitchMethod = "keep-old";
    };
    Service = {
      # `pi-roam` starts Pi's own supervisor in the background and returns. The supervisor restarts
      # the server after a crash and is what the page's Restart button needs.
      Type = "oneshot";
      RemainAfterExit = true;
      WorkingDirectory = "%h";
      ExecStart = "${pi-roam}/bin/pi-roam";
      ExecStop = "${pi-roam}/bin/pi-roam stop";
      # Pi's terminals outlive a server restart.
      KillMode = "process";
      # The start prints an owner sign-in link; keep it out of the journal.
      StandardOutput = "null";
      Environment = [ "SSH_AUTH_SOCK=%h/.bitwarden-ssh-agent.sock" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
