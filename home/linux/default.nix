{
  pkgs,
  ...
}:

{
  imports = [
    ./desktop_entries.nix
    ./dms.nix
    ./herdr.nix
    ./hex.nix
    ./niri.nix
  ];

  # Caps Lock selects the umlauts because Right Alt is mapped to Ctrl.
  xdg.configFile."xkb/symbols/umlauteKeymap" = {
    enable = true;
    text = ''
      default partial alphanumeric_keys
      xkb_symbols "basic" {
      	include "us(altgr-intl)"
      	include "level3(caps_switch)"
      	name[Group1] = "English (US, international with German umlaut)";
      	key <AD03> { [ e, E, EuroSign, cent ] };
      	key <AD07> { [ u, U, udiaeresis, Udiaeresis ] };
      	key <AD09> { [ o, O, odiaeresis, Odiaeresis ] };
      	key <AC01> { [ a, A, adiaeresis, Adiaeresis ] };
      	key <AC02> { [ s, S, ssharp ] };
      };
    '';
  };
  home.keyboard.options = [ "ctrl:ralt_rctrl" ];
  # DMS manages the active cursor theme/size and writes GTK + Niri cursor config.
  home.packages = [
    pkgs.rose-pine-cursor
    # Pi Roam's chats in a terminal. After an update of Pi Roam, both laptops need the rebuild.
    (pkgs.callPackage ../../packages/roam-cli {
      pi-roam = pkgs.callPackage ../../packages/pi-roam.nix { };
    })
  ];
}
