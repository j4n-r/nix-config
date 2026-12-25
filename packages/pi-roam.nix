{
  autoPatchelfHook,
  fetchurl,
  stdenv,
}:

# Pi Roam stable release from https://dl.earendil.com/pi-roam/stable/manifest.json.
# To update: fetch that manifest and copy `build`, `node`, `piEnv`, and the
# `pi-roam`, `node.linux-x64`, `piEnv.linux-x64`, and `piEnv.linux-arm64` filenames and
# sha256 values below.
let
  build = "202612211633";
  baseUrl = "https://dl.earendil.com/pi-roam/stable/files";

  roamSrc = fetchurl {
    url = "${baseUrl}/pi-roam-${build}.tar.gz";
    sha256 = "2cdf2cf46eb96694ec51419f9534ada349438ea649ede76ee091a9e57dd31c22";
  };

  nodeSrc = fetchurl {
    url = "${baseUrl}/node-v26.15.1-esbuild-0.28.2-linux-x64-atomic-5d56a4356945d72d0279f4c3.tar.gz";
    sha256 = "5d56a4356945d72d0279f4c3639103a393dd7d19750bddb0033239e29a54c8bf";
  };

  piEnvSrc = fetchurl {
    url = "${baseUrl}/pi-env-1.10.0-build.${build}-linux-x64.tar.gz";
    sha256 = "e2b0001a9c69326fdc62dcfbbf41bd8147928091185263be1d7495d945791b5b";
  };

  # Never runs here: Pi copies it to ARM machines added as SSH hosts (j4n-r-rpi5).
  piEnvArm64Src = fetchurl {
    url = "${baseUrl}/pi-env-1.10.0-build.${build}-linux-arm64.tar.gz";
    sha256 = "3765ea2b809c84727bfda0be1ffa6889f84796537063ed48994096a83bbd596d";
  };
in
stdenv.mkDerivation {
  pname = "pi-roam";
  version = build;

  # Its libraries alone, which roam-cli is built with.
  passthru.libraries = roamSrc;

  dontUnpack = true;
  dontBuild = true;
  dontStrip = true;
  # Patch only the bundled Linux x86_64 Node runtime; node_modules also
  # contains darwin/arm64 esbuild stubs and quickjs-wasi .so modules.
  dontAutoPatchelf = true;

  nativeBuildInputs = [ autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/lib/pi-roam/node" "$out/lib/pi-roam/pi-env" "$out/bin"
    tar -xzf "${roamSrc}" -C "$out/lib/pi-roam"
    tar -xzf "${nodeSrc}" -C "$out/lib/pi-roam/node"
    tar -xzf "${piEnvSrc}" -C "$out/lib/pi-roam/pi-env"
    tar -xzf "${piEnvArm64Src}" -C "$out/lib/pi-roam/pi-env"

    chmod +x "$out/lib/pi-roam/bin/pi-roam" \
      "$out/lib/pi-roam/node/bin/node" \
      "$out/lib/pi-roam/node/bin/esbuild" \
      "$out/lib/pi-roam/pi-env/pi-env-linux-x64/pi-env" \
      "$out/lib/pi-roam/pi-env/pi-env-linux-arm64/pi-env"

    ln -s "$out/lib/pi-roam/bin/pi-roam" "$out/bin/pi-roam"

    runHook postInstall
  '';

  postFixup = ''
    autoPatchelf "$out/lib/pi-roam/node"
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/pi-roam" --help >/dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = "Pi Roam local server and CLI";
    homepage = "https://pi.dev/roam";
    mainProgram = "pi-roam";
    platforms = [ "x86_64-linux" ];
  };
}
