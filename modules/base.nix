{
  pkgs,
  unstable,
  ...
}:
{
  services.tailscale.enable = true;

  nix.settings.extra-substituters = [
    "http://netcache:5000"
    "https://nix-cache.duxlabs.dev"
    "https://nix-community.cachix.org"
    "https://devenv.cachix.org"
    "https://cache.numtide.com"
  ];
  nix.settings.extra-trusted-public-keys = [
    "netcache-harmonia:FEsNDGrN7d+/qSC32zh6BPs7drDXDt7oXkUDyYxyKTA="
    "dux-1:lrBykuzHKu9F6WsCbK83C9/uOrfqUY1kflRZtrUcMF0="
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw"
    "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
  ];

  programs.bash = {
    interactiveShellInit = ''
      # Interactive bash hands over to nu. Scripts and `bash -c` (Pi's agent, pi-env) keep bash: they are
      # not interactive or set BASH_EXECUTION_STRING. A bash started from nu stays bash.
      if [[ $(${pkgs.procps}/bin/ps --no-header --pid=$PPID --format=comm) != "nu" && -z ''${BASH_EXECUTION_STRING} ]]
      then
        shopt -q login_shell && LOGIN_OPTION='--login' || LOGIN_OPTION=""
        exec ${pkgs.nushell}/bin/nu $LOGIN_OPTION
      fi
    '';
  };
  documentation.dev.enable = true;
  # Home Manager runs this as a single command, not a shell snippet, so "$1" needs a real script.
  home-manager.backupCommand = "${pkgs.writeShellScript "hm-backup" ''
    mv -f "$1" "$1.backup"
  ''}";
  environment.systemPackages = [
    unstable.herdr
    pkgs.neovim
    pkgs.helix
    pkgs.vim
    pkgs.tldr
    pkgs.bat
    pkgs.fzf
    pkgs.rclone
    pkgs.jq
    pkgs.just
    pkgs.gnumake
    pkgs.gh
    pkgs.zip
    pkgs.unzip
    pkgs.xz
    pkgs.ripgrep
    pkgs.fd
    pkgs.dust
    pkgs.wget
    pkgs.curl
    pkgs.nmap
    pkgs.perf
    pkgs.flamegraph
    pkgs.proton-vpn-cli
    pkgs.ffmpeg
    pkgs.sops
    pkgs.file
    pkgs.findutils
    pkgs.which
    pkgs.tree
    pkgs.man-pages
    pkgs.man-pages-posix
  ];
}
