{ ... }:

# Nushell alongside fish (herdr and Ghostty open nu). Starship, zoxide and
# direnv hook into nu automatically through home.shell.enableNushellIntegration.
{
  programs.nushell = {
    enable = true;
    loadSessionVariables = false;

    settings.show_banner = false;

    settings.completions.algorithm = "substring";

    # Nu marks invalid input (such as an undefined $variable) as white on red,
    # which is unreadable with Rose Pine. Use red underlined text instead.
    # Set as a whole record: `settings` sets fields one by one and would keep
    # the default red background.
    extraConfig = ''
      $env.config.color_config.shape_garbage = { fg: red attr: u }

      # herdr-core restores kept terminals at boot, before niri runs, so their
      # shells start without WAYLAND_DISPLAY/DISPLAY and programs started in
      # them (claude, agy) cannot reach the clipboard through wl-paste.
      # Before each command in such a Herdr shell, copy the session's display
      # variables from the systemd user manager, where niri imports them.
      # pre_execution, not pre_prompt: a restored shell is already waiting at
      # its first prompt when niri starts. Skipped over SSH and outside Herdr
      # (herdr-core gives new terminals these variables itself).
      $env.config.hooks.pre_execution = ($env.config.hooks.pre_execution? | default [] | append {||
        if ($env.HC_TERMINAL_ID? | is-empty) or ($env.SSH_CONNECTION? | is-not-empty) or ($env.WAYLAND_DISPLAY? | is-not-empty) {
          return
        }
        let wanted = [WAYLAND_DISPLAY DISPLAY NIRI_SOCKET XDG_CURRENT_DESKTOP XDG_SESSION_TYPE]
        let session = (try { systemctl --user show-environment } catch { "" })
          | lines
          | parse "{key}={value}"
          | where key in $wanted
          | reduce --fold {} {|row, acc| $acc | upsert $row.key $row.value }
        let wayland = ($session.WAYLAND_DISPLAY? | default "")
        let runtime = ($env.XDG_RUNTIME_DIR? | default "")
        if ($wayland | is-empty) or ($runtime | is-empty) or not ($runtime | path join $wayland | path exists) {
          return
        }
        # Only fill in what is missing; never override values already set.
        load-env ($session | reject --optional ...($env | columns))
      })
    '';

    # Mirrors the fish aliases. Plain `ls` stays nu's structured builtin.
    shellAliases = {
      cat = "bat";
      copy = "dms clipboard copy";
      za = "zathura";
    };

    extraEnv = ''
      # Binaries installed with `go install`.
      $env.PATH = ($env.PATH | split row (char esep) | prepend ($env.HOME | path join "go" "bin") | uniq)
    '';
  };

  # Completions for external commands, which nu lacks out of the box.
  # Kept out of fish so fish keeps its own completions.
  programs.carapace = {
    enable = true;
    enableFishIntegration = false;
  };
}
