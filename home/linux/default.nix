{
  pkgs,
  ...
}:

{
  imports = [
    ./gtk.nix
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
  home.pointerCursor = {
    enable = true;
    name = "BreezeX-RosePineDawn-Linux";
    package = pkgs.rose-pine-cursor;
    size = 32;
    gtk.enable = true;
    x11.enable = true;
  };
}
