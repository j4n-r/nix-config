{ ... }:

{
  home.username = "j4n-r";
  home.homeDirectory = "/home/j4n-r";

  # Pin only Hex to the laptop's digital mic; every other app keeps the system
  # default input (the AirPods for calls). Hex records through PipeWire's ALSA
  # plugin, which sends the stream to PIPEWIRE_NODE instead of the default.
  systemd.user.services.hex.Service.Environment = [
    "PIPEWIRE_NODE=hex_mic"
  ];

  # The digital mic's left channel is stuck at a constant offset and its right
  # channel is quiet (speech around -54 dBFS), so Hex's speech detector drops
  # short dictations. This source takes only the right channel and adds 18 dB.
  # PipeWire reads it at startup: systemctl --user restart pipewire
  xdg.configFile."pipewire/pipewire.conf.d/90-hex-mic.conf".text = ''
    context.modules = [
      { name = libpipewire-module-filter-chain
        args = {
          node.description = "Hex Mic"
          media.name = "Hex Mic"
          audio.channels = 1
          audio.position = [ MONO ]
          filter.graph = {
            nodes = [
              { type = builtin name = gain label = mixer control = { "Gain 1" = 8.0 } }
            ]
            inputs = [ "gain:In 1" ]
            outputs = [ "gain:Out" ]
          }
          capture.props = {
            node.name = "capture.hex_mic"
            audio.position = [ FR ]
            stream.dont-remix = true
            node.passive = true
            target.object = "alsa_input.pci-0000_03_00.6.HiFi__Mic1__source"
          }
          playback.props = {
            node.name = "hex_mic"
            media.class = Audio/Source
          }
        }
      }
    ]
  '';

  # delta: syntax-highlighting diff pager (used by git diff and lazygit)
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      # keep plain; lazygit passes its own flags ("delta --dark --paging=never")
      navigate = true;
      line-numbers = true;
      side-by-side = true;
    };
  };

  programs.lazygit = {
    enable = true;
    package = null; # Both laptops install lazygit through modules/dev.nix.
    settings = {
      git = {
        paging = {
          colorArg = "always";
          pager = "delta --dark --paging=never --side-by-side=false";
        };
        diffContextSize = 6;
      };
    };
  };

  imports = [
    ../../home/linux
    ../../home/base
  ];

  # Headless Amp runner so threads can be started on this PC from ampcode.com
  # and the iOS app. Starts at boot (user lingering is enabled in default.nix).
  systemd.user.services.amp-runner = {
    Unit = {
      Description = "Amp runner (amp --no-tui)";
      After = [ "network-online.target" ];
      Wants = [ "network-online.target" ];
    };
    Service = {
      WorkingDirectory = "%h";
      ExecStart = builtins.concatStringsSep " " [
        "/run/current-system/sw/bin/amp --no-tui"
        "--runner-id j4n-r-hmb"
        "--discover-dirs=%h/dev"
        "--discover-dirs=%h/arrivo"
        "--dir %h/nix-config"
        "--dir %h/me"
        "--dir %h/vault"
        "--remote-control-terminal"
      ];
      # User services get a minimal PATH; give threads the same tools as a login shell.
      Environment = [
        "PATH=/run/wrappers/bin:%h/.nix-profile/bin:/etc/profiles/per-user/j4n-r/bin:/run/current-system/sw/bin"
        "SSH_AUTH_SOCK=%h/.bitwarden-ssh-agent.sock"
      ];
      Restart = "always";
      RestartSec = 10;
    };
    Install.WantedBy = [ "default.target" ];
  };

  home.stateVersion = "24.11";
}
