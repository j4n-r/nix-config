{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  wayland,
  libxkbcommon,
  vulkan-loader,
  fontconfig,
  libx11,
  libxcb,
  glib,
  icu,
  alsa-lib,
  libpulseaudio,
  gst_all_1,
  sane-backends,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "darkline";
  version = "1.1.1";

  src = fetchurl {
    url = "https://github.com/anomalyco/darkline/releases/download/v${finalAttrs.version}/darkline-${finalAttrs.version}-linux-x64.tar.gz";
    hash = "sha256-YKozfeVv46tdp4FevTD2Uumn2NxKKKa7J7IVoS9VGDY=";
  };

  sourceRoot = ".";

  nativeBuildInputs = [
    autoPatchelfHook
  ];

  buildInputs = [
    stdenv.cc.cc.lib
  ];

  appendRunpaths = [
    "/run/opengl-driver/lib"
  ];

  runtimeDependencies = [
    wayland
    libxkbcommon
    vulkan-loader
    fontconfig.lib
    libx11
    libxcb
    glib.out
    icu
    alsa-lib
    libpulseaudio
    gst_all_1.gstreamer.out
    gst_all_1.gst-plugins-base
    sane-backends
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 darkline "$out/bin/darkline"
    install -Dm755 darkline-desktop "$out/bin/darkline-desktop"

    install -Dm644 anomaly.darkline.desktop "$out/share/applications/anomaly.darkline.desktop"
    substituteInPlace "$out/share/applications/anomaly.darkline.desktop" \
      --replace-fail '@GENERIC@' 'PDF Reader' \
      --replace-fail '@COMMENT@' 'Read, edit, and annotate PDF documents'

    mkdir -p "$out/share"
    cp -r icons "$out/share/icons"

    runHook postInstall
  '';

  meta = {
    description = "Free, native PDF reader, editor, CLI, and MCP server";
    homepage = "https://anoma.ly/darkline/";
    license = with lib.licenses; [
      asl20
      mit
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "darkline-desktop";
  };
})
