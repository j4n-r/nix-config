{
  pkgs,
  config,
  ...
}:
{

  # The homeAssistantMonitor plugin imports QtWebSockets, which the dms wrapper
  # doesn't ship; the wrapper prefixes its own QML path, so this is appended.
  # QT_QPA_PLATFORMTHEME must also be visible to dms.service for qtengine theming.
  systemd.user.services.dms.Service.Environment = [
    "NIXPKGS_QT6_QML_IMPORT_PATH=${pkgs.kdePackages.qtwebsockets}/${pkgs.qt6.qtbase.qtQmlPrefix}"
    "QT_QPA_PLATFORMTHEME=qtengine"
  ];

  # Quickshell's QML cache is keyed by path + mtime, and every Nix store file has
  # mtime 1, so an edited local plugin keeps loading its stale compiled copy.
  xdg.configFile."dms/plugins/togglTrack".onChange = ''
    rm -rf "${config.xdg.cacheHome}/quickshell/qmlcache"
  '';

  programs.dsearch.enable = true;

  programs.dank-material-shell = {
    enable = true;
    # Dux Calendar (modules/nixos/desktop.nix) replaces khal.
    enableCalendarEvents = false;
    niri = {
      enableKeybinds = false;
      enableSpawn = false;
      includes = {
        enable = true;
        override = false; # Let niri.nix override the generated layout.
        originalFileName = "home-manager";
        filesToInclude = [
          "alttab"
          "animations"
          "colors"
          "cursor"
          "layout"
          "outputs"
          "wpblur"
        ];
      };
    };
    systemd = {
      enable = true;
      restartIfChanged = true;
    };

    settings = {
      # Without this DMS treats the file as pre-2.0 and reruns every migration on
      # each load, e.g. doubling all controlCenterWidgets widths. Bump with DMS.
      configVersion = 52;
      monoFontFamily = "JetBrainsMono NF";
      soundsEnabled = false;
      acMonitorTimeout = 600;
      acLockTimeout = 300;
      # DMS has its own idle suspend timer, independent of logind's lid policy.
      acSuspendTimeout = 0;
      batterySuspendTimeout = 0;

      batteryNotifyLow = true;
      batteryLowThreshold = 20;
      batteryNotifyCritical = true;
      batteryCriticalThreshold = 10;

      currentThemeName = "dynamic";
      currentThemeCategory = "dynamic";
      dynamicTheming = true;
      customThemeFile = "/home/j4n-r/.config/dms/themes/rosePine/theme.json";
      registryThemeVariants = {
        rosePine = "rosePine";
      };
      matugenScheme = "scheme-tonal-spot";
      iconThemeDark = "dux-icons";

      cursorSettings = {
        theme = "BreezeX-RosePineDawn-Linux";
        size = 27;
        niri = {
          hideWhenTyping = false;
          hideAfterInactiveMs = 0;
        };
        hyprland = {
          hideOnKeyPress = false;
          hideOnTouch = false;
          inactiveTimeout = 0;
        };
        dwl = {
          cursorHideTimeout = 0;
        };
      };

      barConfigs = [
        {
          id = "default";
          name = "Main Bar";
          enabled = true;
          position = 1;
          screenPreferences = [ "all" ];
          showOnLastDisplay = true;
          leftWidgets = [
            "workspaceSwitcher"
            "focusedWindow"
          ];
          centerWidgets = [
            "music"
            "clock"
          ];
          rightWidgets = [
            "togglTrack"
            {
              id = "dankPomodoroTimer";
              enabled = true;
              overflowMode = "always";
            }
            "homeAssistantMonitor"
            "dankscale"
            {
              id = "sysmon";
              enabled = true;
              popout = "processes";
              metrics = [
                {
                  device = "cpu";
                  vals = [ "usage" ];
                }
                {
                  device = "memory";
                  vals = [ "used" ];
                }
                {
                  device = "disk";
                  vals = [ "space" ];
                  mount = "/";
                }
              ];
            }
            {
              id = "notificationButton";
              enabled = true;
            }
            {
              id = "battery";
              enabled = true;
            }
            {
              id = "controlCenterButton";
              enabled = true;
              showAudioPercent = true;
              showBrightnessIcon = true;
              showBrightnessPercent = false;
              showMicIcon = false;
              showBatteryIcon = true;
            }
            {
              id = "systemTray";
              enabled = true;
            }
          ];
          spacing = 0;
          edgeSpacing = 0;
          innerPadding = 4;
          bottomGap = -2;
          transparency = 100;
          widgetTransparency = 0.7;
          squareCorners = true;
          noBackground = false;
          gothCornersEnabled = false;
          gothCornerRadiusOverride = false;
          gothCornerRadiusValue = 16;
          borderEnabled = false;
          borderColor = "secondary";
          borderOpacity = 1;
          borderThickness = 1;
          fontScale = 1.1;
          autoHide = false;
          autoHideDelay = 250;
          openOnOverview = false;
          visible = true;
          popupGapsAuto = true;
          popupGapsManual = 42;
          maximizeDetection = true;
          shadowOpacity = 10;
          shadowClorMode = "primary";
          shadowIntensity = 10;
          widgetOutlineEnabled = false;
          # What the 2.0 migration set; keeps the custom transparency above.
          followInterfaceStyle = false;
          widgetFollowInterfaceStyle = false;
        }
      ];
    };

    session = {
      isLightMode = false;
      weatherLocation = "Berlin";
      weatherCoordinates = "52.5173885,13.3951309";
      wallpaperPath = "/home/j4n-r/nix-config/wallpapers/abstract.jpeg";
    };

    clipboardSettings = {
      maxHistory = 25;
      maxEntrySize = 5242880;
      autoClearDays = 1;
      clearAtStartup = true;
      disabled = false;
      disableHistory = false;
      disablePersist = true;
    };

    managePluginSettings = true;
    plugins = {
      dankPomodoroTimer.enable = true;

      # Tailscale; needs the operator flag set in modules/nixos/desktop.nix.
      dankscale.enable = true;

      homeAssistantMonitor = {
        enable = true;
        settings = {
          hassUrl = "http://192.168.0.46:8123";
          # Decrypted by sops-nix (modules/nixos/desktop.nix).
          hassTokenPath = "/run/secrets/home-assistant-token";
        };
      };

      # Local plugin, see ./dms-plugins/togglTrack.
      togglTrack = {
        enable = true;
        src = ./dms-plugins/togglTrack;
        settings = {
          # Decrypted by sops-nix (modules/nixos/desktop.nix).
          tokenPath = "/run/secrets/toggl-api-token";
          pollMinutes = "5";
          showDescription = true;
        };
      };

      mediaPlayer = {
        enable = true;
        settings.preferredSource = "spotify";
      };
    };

  };
}
