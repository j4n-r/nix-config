{ ... }:

{
  home.file.".pi/agent/keybindings.json".text = builtins.toJSON {
    # Emacs-style navigation for slash-command and other selectors.
    "tui.select.up" = [
      "up"
      "ctrl+p"
    ];
    "tui.select.down" = [
      "down"
      "ctrl+n"
    ];
    "tui.editor.deleteWordBackward" = [
      "alt+backspace"
    ];

    # Ctrl+P is otherwise globally bound to model cycling, which takes
    # precedence over the slash-command completion list.
    "app.model.cycleForward" = [ ];
  };
}
