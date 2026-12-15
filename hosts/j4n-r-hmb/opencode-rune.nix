{ pkgs, ... }:

let
  # OpenCode Desktop rewritten in Rust on Rune, dev channel (not in llm-agents.nix).
  # To update: `curl -sI https://anoma.ly/release/opencode/desktop-rune/dev/linux-x64-appimage`
  # redirects to files/<sha256>/OpenCode-Rune-<version>-linux-x64.AppImage. Copy the
  # version and the <sha256> into `version` and `sha256` below; the URL path is the
  # file's SHA-256, so it never changes under the same version.
  opencode-rune =
    let
      pname = "opencode-rune";
      version = "0.0.0-dev-610";
      sha256 = "b2a628e56d35955d67feb040a336e0fec66029758781d5f23934e8fa3f948f7b";
      src = pkgs.fetchurl {
        url = "https://anoma.ly/release/opencode/files/${sha256}/OpenCode-Rune-${version}-linux-x64.AppImage";
        inherit sha256;
      };
      contents = pkgs.appimageTools.extractType2 { inherit pname version src; };
    in
    pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      extraInstallCommands = ''
        install -Dm444 ${contents}/opencode-rune.desktop -t $out/share/applications
        install -Dm444 ${contents}/usr/share/icons/hicolor/512x512/apps/opencode-rune.png \
          -t $out/share/icons/hicolor/512x512/apps
      '';
      meta.mainProgram = "opencode-rune";
    };
in
{
  home.packages = [ opencode-rune ];
}
