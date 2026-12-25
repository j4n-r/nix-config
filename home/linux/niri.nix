{ osConfig, ... }:
let
  dms =
    args:
    [
      "dms"
      "ipc"
      "call"
    ]
    ++ args;
in
{
  programs.niri = {
    enable = true;
    package = osConfig.programs.niri.package;
    settings = {
      config-notification.disable-failed = true;
      gestures.hot-corners = {
        top-left = false;
        top-right = false;
        bottom-left = false;
        bottom-right = false;
      };
      workspaces = {
        emacs.open-on-output = "DP-1";
        browser.open-on-output = "DP-1";
        term.open-on-output = "DP-1";
      };
      input = {
        mod-key = "Super";
        keyboard = {
          numlock = true;
          xkb = {
            layout = "umlauteKeymap";
            variant = "basic";
            options = "ctrl:ralt_rctrl";
          };
        };
        touchpad = {
          tap = true;
          natural-scroll = true;
        };
      };
      layout = {
        gaps = 0;
        focus-ring = {
          enable = false;
          width = 2;
        };
        background-color = "transparent";
        center-focused-column = "never";
        preset-column-widths = [
          { proportion = 0.5; }
          { proportion = 1.0; }
        ];
        default-column-width.proportion = 1.0;
        border = {
          enable = false;
          width = 1;
          active.color = "#707070";
          inactive.color = "#d0d0d0";
          urgent.color = "#cc4444";
        };
        shadow = {
          enable = true;
          softness = 30;
          spread = 5;
          offset = {
            x = 0;
            y = 5;
          };
          color = "#0007";
        };
      };
      outputs = {
        "eDP-1" = {
          mode = {
            width = 2520;
            height = 1680;
            refresh = 60.001;
          };
          scale = 1.5;
          position = {
            x = 0;
            y = 480;
          };
        };
        "DP-1" = {
          mode = {
            width = 3840;
            height = 2160;
            refresh = 120.000;
          };
          scale = 1.5;
          position = {
            x = 1120;
            y = 0;
          };
          variable-refresh-rate = false;
          focus-at-startup = true;
        };
      };
      layer-rules = [
        {
          matches = [ { namespace = "^quickshell$"; } ];
          place-within-backdrop = true;
        }
      ];
      overview.workspace-shadow.enable = false;
      environment = {
        XDG_CURRENT_DESKTOP = "niri";
        QT_QPA_PLATFORM = "wayland";
        QT_QPA_PLATFORMTHEME = "qtengine";
        ELECTRON_OZONE_PLATFORM_HINT = "auto";
      };
      hotkey-overlay.skip-at-startup = true;
      prefer-no-csd = true;
      screenshot-path = "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png";
      window-rules = [
        # DMS's layout.kdl rounds every window (geometry-corner-radius 16). Niri
        # only drops that for maximized/fullscreen windows, not for full-width
        # columns with gaps 0, so square the corners here (included after DMS).
        {
          geometry-corner-radius = {
            top-left = 0.0;
            top-right = 0.0;
            bottom-left = 0.0;
            bottom-right = 0.0;
          };
        }
        {
          matches = [ { app-id = "^org\\.gnome\\."; } ];
          draw-border-with-background = false;
          clip-to-geometry = true;
        }
        {
          matches = [
            { app-id = "^gnome-control-center$"; }
            { app-id = "^pavucontrol$"; }
            { app-id = "^nm-connection-editor$"; }
          ];
          default-column-width.proportion = 0.5;
          open-floating = false;
        }
        {
          matches = [
            { app-id = "^gnome-calculator$"; }
            { app-id = "^galculator$"; }
            { app-id = "^blueman-manager$"; }
            { app-id = "^dev\\.duxlabs\\.files(\\..+)?$"; }
            { app-id = "^steam$"; }
            { app-id = "^xdg-desktop-portal$"; }
          ];
          open-floating = true;
        }
        {
          matches = [
            { app-id = "com.mitchellh.ghostty"; }
          ];
          draw-border-with-background = false;
        }
        {
          matches = [ { app-id = "org.quickshell$"; } ];
          open-floating = true;
        }
      ];
      debug.honor-xdg-activation-with-invalid-serial = true;
      # Focus a new window only when it was launched with an activation token
      # (user launches), so windows that agents open in the background, such as
      # test VMs, don't steal focus.
      debug.strict-new-window-focus-policy = true;
      # Niri's own window switcher keys but Alt+` and Alt+Shift+`, which Helix uses. Super+` still
      # goes through the windows of one app.
      recent-windows.binds = {
        "Alt+Tab".action.next-window = { };
        "Alt+Shift+Tab".action.previous-window = { };
        "Mod+Shift+Tab".action.previous-window = { };
        "Mod+grave".action.next-window.filter = "app-id";
        "Mod+Shift+grave".action.previous-window.filter = "app-id";
      };
      binds = {
        "Super+Tab" = {
          repeat = false;
          action.toggle-overview = [ ];
        };
        "Mod+Shift+Slash".action.show-hotkey-overlay = [ ];
        "Super+Space" = {
          hotkey-overlay.title = "Application Launcher";
          action.spawn = dms [
            "spotlight"
            "toggle"
          ];
        };
        "Super+V" = {
          hotkey-overlay.title = "Clipboard Manager";
          action.spawn = dms [
            "clipboard"
            "toggle"
          ];
        };
        "Super+M" = {
          hotkey-overlay.title = "Task Manager";
          action.spawn = dms [
            "processlist"
            "focusOrToggle"
          ];
        };
        "Super+Shift+Space" = {
          hotkey-overlay.title = "Power Menu: Toggle";
          action.spawn = dms [
            "powermenu"
            "toggle"
          ];
        };
        "Mod+Comma" = {
          hotkey-overlay.title = "Settings";
          action.spawn = dms [
            "settings"
            "focusOrToggle"
          ];
        };
        "Mod+Y" = {
          hotkey-overlay.title = "Browse Wallpapers";
          action.spawn = dms [
            "dankdash"
            "wallpaper"
          ];
        };
        "Mod+N" = {
          hotkey-overlay.title = "Notification Center";
          action.spawn = dms [
            "notifications"
            "toggle"
          ];
        };
        "Mod+Shift+N" = {
          hotkey-overlay.title = "Notepad";
          action.spawn = dms [
            "notepad"
            "toggle"
          ];
        };
        "Super+X" = {
          hotkey-overlay.title = "Lock Screen";
          action.spawn = dms [
            "lock"
            "lock"
          ];
        };
        "Super+B" = {
          hotkey-overlay.title = "Toggle Bar";
          action.spawn = dms [
            "bar"
            "toggle"
            "index"
            "0"
          ];
        };
        "Mod+Shift+E".action.quit = [ ];
        "Ctrl+Alt+Delete" = {
          hotkey-overlay.title = "Task Manager";
          action.spawn = dms [
            "processlist"
            "focusOrToggle"
          ];
        };
        "XF86AudioRaiseVolume" = {
          allow-when-locked = true;
          action.spawn = dms [
            "audio"
            "increment"
            "3"
          ];
        };
        "XF86AudioLowerVolume" = {
          allow-when-locked = true;
          action.spawn = dms [
            "audio"
            "decrement"
            "3"
          ];
        };
        "XF86AudioMute" = {
          allow-when-locked = true;
          action.spawn = dms [
            "audio"
            "mute"
          ];
        };
        "XF86AudioMicMute" = {
          allow-when-locked = true;
          action.spawn = dms [
            "audio"
            "micmute"
          ];
        };
        "XF86AudioPause" = {
          allow-when-locked = true;
          action.spawn = dms [
            "mpris"
            "playPause"
          ];
        };
        "XF86AudioPlay" = {
          allow-when-locked = true;
          action.spawn = dms [
            "mpris"
            "playPause"
          ];
        };
        "XF86AudioPrev" = {
          allow-when-locked = true;
          action.spawn = dms [
            "mpris"
            "previous"
          ];
        };
        "XF86AudioNext" = {
          allow-when-locked = true;
          action.spawn = dms [
            "mpris"
            "next"
          ];
        };
        "XF86MonBrightnessUp" = {
          allow-when-locked = true;
          action.spawn = dms [
            "brightness"
            "increment"
            "5"
            ""
          ];
        };
        "XF86MonBrightnessDown" = {
          allow-when-locked = true;
          action.spawn = dms [
            "brightness"
            "decrement"
            "5"
            ""
          ];
        };
        "Super+Q" = {
          repeat = false;
          action.close-window = [ ];
        };
        "Super+Shift+F".action.fullscreen-window = [ ];
        "Super+T".action.toggle-window-floating = [ ];
        "Mod+Shift+T".action.toggle-window-floating = [ ];
        "Mod+Shift+V".action.switch-focus-between-floating-and-tiling = [ ];
        "Mod+W".action.toggle-column-tabbed-display = [ ];
        "Mod+Left".action.focus-column-left = [ ];
        "Mod+Down".action.focus-window-down = [ ];
        "Mod+Up".action.focus-window-up = [ ];
        "Mod+Right".action.focus-column-right = [ ];
        "Mod+H".action.focus-column-left = [ ];
        "Mod+J".action.focus-window-down = [ ];
        "Mod+K".action.focus-window-up = [ ];
        "Mod+L".action.focus-column-right = [ ];
        "Mod+Shift+Left".action.move-column-left = [ ];
        "Mod+Shift+Down".action.move-window-down = [ ];
        "Mod+Shift+Up".action.move-window-up = [ ];
        "Mod+Shift+Right".action.move-column-right = [ ];
        "Mod+Shift+H".action.move-column-left = [ ];
        "Mod+Shift+J".action.move-window-down = [ ];
        "Mod+Shift+K".action.move-window-up = [ ];
        "Mod+Shift+L".action.move-column-right = [ ];
        "Mod+Home".action.focus-column-first = [ ];
        "Mod+End".action.focus-column-last = [ ];
        "Mod+Ctrl+Home".action.move-column-to-first = [ ];
        "Mod+Ctrl+End".action.move-column-to-last = [ ];
        "Mod+Ctrl+Left".action.focus-monitor-left = [ ];
        "Mod+Ctrl+Right".action.focus-monitor-right = [ ];
        "Mod+Ctrl+H".action.focus-monitor-left = [ ];
        "Mod+Ctrl+J".action.focus-monitor-down = [ ];
        "Mod+Ctrl+K".action.focus-monitor-up = [ ];
        "Mod+Ctrl+L".action.focus-monitor-right = [ ];
        "Mod+Shift+Ctrl+Left".action.move-column-to-monitor-left = [ ];
        "Mod+Shift+Ctrl+Down".action.move-column-to-monitor-down = [ ];
        "Mod+Shift+Ctrl+Up".action.move-column-to-monitor-up = [ ];
        "Mod+Shift+Ctrl+Right".action.move-column-to-monitor-right = [ ];
        "Mod+Shift+Ctrl+H".action.move-column-to-monitor-left = [ ];
        "Mod+Shift+Ctrl+J".action.move-column-to-monitor-down = [ ];
        "Mod+Shift+Ctrl+K".action.move-column-to-monitor-up = [ ];
        "Mod+Shift+Ctrl+L".action.move-column-to-monitor-right = [ ];
        "Mod+Page_Down".action.focus-workspace-down = [ ];
        "Mod+Page_Up".action.focus-workspace-up = [ ];
        "Mod+U".action.focus-workspace-down = [ ];
        "Mod+I".action.focus-workspace-up = [ ];
        "Mod+Ctrl+Down".action.move-column-to-workspace-down = [ ];
        "Mod+Ctrl+Up".action.move-column-to-workspace-up = [ ];
        "Mod+Ctrl+U".action.move-column-to-workspace-down = [ ];
        "Mod+Ctrl+I".action.move-column-to-workspace-up = [ ];
        "Mod+Shift+Page_Down".action.move-workspace-down = [ ];
        "Mod+Shift+Page_Up".action.move-workspace-up = [ ];
        "Mod+Shift+U".action.move-workspace-down = [ ];
        "Mod+Shift+I".action.move-workspace-up = [ ];
        "Mod+WheelScrollDown" = {
          cooldown-ms = 150;
          action.focus-workspace-down = [ ];
        };
        "Mod+WheelScrollUp" = {
          cooldown-ms = 150;
          action.focus-workspace-up = [ ];
        };
        "Mod+Ctrl+WheelScrollDown" = {
          cooldown-ms = 150;
          action.move-column-to-workspace-down = [ ];
        };
        "Mod+Ctrl+WheelScrollUp" = {
          cooldown-ms = 150;
          action.move-column-to-workspace-up = [ ];
        };
        "Mod+WheelScrollRight".action.focus-column-right = [ ];
        "Mod+WheelScrollLeft".action.focus-column-left = [ ];
        "Mod+Ctrl+WheelScrollRight".action.move-column-right = [ ];
        "Mod+Ctrl+WheelScrollLeft".action.move-column-left = [ ];
        "Mod+Shift+WheelScrollDown".action.focus-column-right = [ ];
        "Mod+Shift+WheelScrollUp".action.focus-column-left = [ ];
        "Mod+Ctrl+Shift+WheelScrollDown".action.move-column-right = [ ];
        "Mod+Ctrl+Shift+WheelScrollUp".action.move-column-left = [ ];
        "Mod+1".action.focus-workspace = 1;
        "Mod+2".action.focus-workspace = 2;
        "Mod+3".action.focus-workspace = 3;
        "Mod+4".action.focus-workspace = 4;
        "Mod+5".action.focus-workspace = 5;
        "Mod+6".action.focus-workspace = 6;
        "Mod+7".action.focus-workspace = 7;
        "Mod+8".action.focus-workspace = 8;
        "Mod+9".action.focus-workspace = 9;
        "Mod+Shift+1".action.move-column-to-workspace = 1;
        "Mod+Shift+2".action.move-column-to-workspace = 2;
        "Mod+Shift+3".action.move-column-to-workspace = 3;
        "Mod+Shift+4".action.move-column-to-workspace = 4;
        "Mod+Shift+5".action.move-column-to-workspace = 5;
        "Mod+Shift+6".action.move-column-to-workspace = 6;
        "Mod+Shift+7".action.move-column-to-workspace = 7;
        "Mod+Shift+8".action.move-column-to-workspace = 8;
        "Mod+Shift+9".action.move-column-to-workspace = 9;
        "Mod+BracketLeft".action.consume-or-expel-window-left = [ ];
        "Mod+BracketRight".action.consume-or-expel-window-right = [ ];
        "Mod+Period".action.expel-window-from-column = [ ];
        "Mod+F".action.switch-preset-column-width = [ ];
        "Mod+R".action.switch-preset-column-width = [ ];
        "Mod+Shift+R".action.switch-preset-window-height = [ ];
        "Mod+Ctrl+R".action.reset-window-height = [ ];
        "Mod+Ctrl+F".action.expand-column-to-available-width = [ ];
        "Mod+C".action.center-column = [ ];
        "Mod+Ctrl+C".action.center-visible-columns = [ ];
        "Mod+Minus".action.set-column-width = "-10%";
        "Mod+Equal".action.set-column-width = "+10%";
        "Mod+Shift+Minus".action.set-window-height = "-10%";
        "Mod+Shift+Equal".action.set-window-height = "+10%";
        "XF86Launch1" = {
          hotkey-overlay.title = "Screenshot Region";
          action.spawn = [
            "dms"
            "screenshot"
          ];
        };
        "Ctrl+XF86Launch1" = {
          hotkey-overlay.title = "Screenshot Screen";
          action.spawn = [
            "dms"
            "screenshot"
            "full"
          ];
        };
        "Alt+XF86Launch1" = {
          hotkey-overlay.title = "Screenshot Window";
          action.spawn = [
            "dms"
            "screenshot"
            "window"
          ];
        };
        "Print" = {
          hotkey-overlay.title = "Screenshot Region";
          action.spawn = [
            "dms"
            "screenshot"
          ];
        };
        "Ctrl+Print" = {
          hotkey-overlay.title = "Screenshot Screen";
          action.spawn = [
            "dms"
            "screenshot"
            "full"
          ];
        };
        "Alt+Print" = {
          hotkey-overlay.title = "Screenshot Window";
          action.spawn = [
            "dms"
            "screenshot"
            "window"
          ];
        };
        "Super+S" = {
          hotkey-overlay.title = "Screenshot Region";
          action.spawn = [
            "dms"
            "screenshot"
          ];
        };
        "Super+Shift+S" = {
          hotkey-overlay.title = "Screenshot Annotate";
          action.spawn = [
            "dms"
            "screenshot"
            "draw"
          ];
        };
        "Mod+O" = {
          hotkey-overlay.title = "Toggle Scratchpad";
          action.spawn = dms [
            "scratchpad"
            "toggle"
            ""
          ];
        };
        "Mod+Shift+O" = {
          hotkey-overlay.title = "Move Window to Scratchpad";
          action.spawn = dms [
            "scratchpad"
            "move"
            ""
          ];
        };
        "Mod+Ctrl+O" = {
          hotkey-overlay.title = "Restore Window from Scratchpad";
          action.spawn = dms [
            "scratchpad"
            "restore"
          ];
        };
        "Mod+Escape" = {
          allow-inhibiting = false;
          action.toggle-keyboard-shortcuts-inhibit = [ ];
        };
        "Mod+Shift+P".action.power-off-monitors = [ ];
      };
    };
  };
}
