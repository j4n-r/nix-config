{ pkgs, ... }:

{
  programs.fish = {
    enable = true;
    plugins = [
      {
        name = "bass";
        src = pkgs.fishPlugins.bass.src;
      }
    ];

    shellInit = ''
      # Binaries installed with `go install`.
      fish_add_path -g $HOME/go/bin
    '';

    interactiveShellInit = ''
      # Use Emacs bindings consistently across hosts.
      fish_default_key_bindings

      set -g fish_greeting
      alias cat="bat"
      alias copy="dms clipboard copy"
    '';
  };
}
