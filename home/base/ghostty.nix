{ config, ... }:
{
  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      command = "${config.programs.nushell.package}/bin/nu";
      theme = "dankcolors";
      app-notifications = "no-clipboard-copy,no-config-reload";
      window-theme = "ghostty";
      window-padding-x = 8;
      window-padding-y = 8;
      font-size = 10;
      mouse-hide-while-typing = true;
      gtk-tabs-location = "bottom";
      resize-overlay = "never";
      shell-integration-features = [
        "ssh-env"
        "ssh-terminfo"
      ];
      keybind = [
        "global:super+alt+t=toggle_quick_terminal"
        "ctrl+shift+c=copy_to_clipboard"
        "ctrl+shift+v=paste_from_clipboard"
        "ctrl+enter=unbind"
        "ctrl+shift+f=toggle_fullscreen"
        "ctrl+shift+r=reload_config"
        "ctrl++=increase_font_size:1"
        "ctrl+-=decrease_font_size:1"
      ];
    };
  };
}
