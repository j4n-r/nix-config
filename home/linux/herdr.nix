{
  config,
  inputs,
  lib,
  ...
}:

{
  imports = [
    # Work PR triage panel mod (`custom-prs`), kept in the private nix-private repo.
    inputs.nix-private.homeModules.arrivo-herdr-prs
  ];

  # herdr-core (hc, used by the Herdr desktop app) has its own settings; the
  # herdr TUI's default_shell below does not apply to it. Without this it opens
  # fish for new terminals and for terminals restored at boot.
  xdg.configFile."herdr-core/config.toml".text = ''
    # Managed by home-manager.
    shell = ["nu"]
  '';

  # Herdr desktop app custom layout, keybindings, theme, and mods.
  # Shipped layouts/mods are left untouched so Herdr can overwrite them on start.
  # Mod directories must be symlinked as whole directories (not recursive = true):
  # gpui-shell canonicalizes relative JS imports (e.g. ./bindings.js, ./sidebar.js)
  # and rejects them if they resolve outside the canonicalized mod directory.
  xdg.configFile."herdr-app/AGENTS.local.md".source = ./herdr-app/AGENTS.local.md;
  xdg.configFile."herdr-app/keys.json".source = ./herdr-app/keys.json;
  xdg.configFile."herdr-app/layouts/custom.json".source = ./herdr-app/layouts/custom.json;
  xdg.configFile."herdr-app/themes/rose-pine.json".source = ./herdr-app/themes/rose-pine.json;
  xdg.configFile."herdr-app/mods/prefix".source = ./herdr-app/mods/prefix;
  xdg.configFile."herdr-app/mods/custom-files".source = ./herdr-app/mods/custom-files;
  xdg.configFile."herdr-app/mods/custom-sheet-pane".source = ./herdr-app/mods/custom-sheet-pane;
  xdg.configFile."herdr-app/mods/custom-sheet-side".source = ./herdr-app/mods/custom-sheet-side;
  xdg.configFile."herdr-app/mods/custom-sheet-tabs".source = ./herdr-app/mods/custom-sheet-tabs;

  # Herdr writes zoom, theme, and layout option changes back to settings.json,
  # so seed it only when missing rather than symlinking it read-only.
  home.activation.herdrAppSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    target="${config.xdg.configHome}/herdr-app/settings.json"
    if [ ! -e "$target" ]; then
      run mkdir -p "$(dirname "$target")"
      run install -m 0644 ${./herdr-app/settings.json} "$target"
    fi
  '';

  xdg.configFile."herdr/config.toml".text = ''
    # Managed by home-manager.
    onboarding = false

    [theme]
    name = "rose-pine"

    [terminal]
    default_shell = "nu"
    shell_mode = "login"
    new_cwd = "follow"

    [keys]
    # Direct tab/workspace navigation; prefix bindings remain available too.
    switch_tab = ["prefix+1..9", "ctrl+alt+1..9"]
    switch_workspace = ["prefix+shift+1..9", "ctrl+alt+shift+1..9"]
    previous_tab = ["prefix+p", "ctrl+alt+["]
    next_tab = ["prefix+n", "ctrl+alt+]"]
    # Cycle agents, or jump straight to agent 1-9 (sidebar order).
    next_agent = ["prefix+a", "ctrl+alt+a"]
    previous_agent = ["prefix+shift+a", "ctrl+alt+shift+a"]
    focus_agent = ["prefix+alt+1..9"]
    # prefix+minus is used for workspace 3 below.
    split_horizontal = "prefix+shift+v"
    # Swap the focused pane with its neighbour.
    swap_pane_left = "prefix+shift+h"
    swap_pane_right = "prefix+shift+l"

    # Jump to workspaces 1-5 with prefix + = / + / - / ^ / *.
    [[keys.command]]
    key = "prefix+="
    type = "shell"
    command = "\"$HERDR_BIN_PATH\" workspace focus 1"
    description = "switch to workspace 1"

    [[keys.command]]
    key = "prefix+shift+="
    type = "shell"
    command = "\"$HERDR_BIN_PATH\" workspace focus 2"
    description = "switch to workspace 2"

    [[keys.command]]
    key = "prefix+minus"
    type = "shell"
    command = "\"$HERDR_BIN_PATH\" workspace focus 3"
    description = "switch to workspace 3"

    [[keys.command]]
    key = "prefix+^"
    type = "shell"
    command = "\"$HERDR_BIN_PATH\" workspace focus 4"
    description = "switch to workspace 4"

    [[keys.command]]
    key = "prefix+*"
    type = "shell"
    command = "\"$HERDR_BIN_PATH\" workspace focus 5"
    description = "switch to workspace 5"

    [update]
    channel = "stable"
    version_check = true
    manifest_check = true
  '';
}
