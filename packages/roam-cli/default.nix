# roam, Pi Roam's chats in a terminal, as one file: its own code, the Pi CLI's screen parts from npm, and Pi Roam's
# libraries from `pi-roam` here, so it always speaks the version the server is updated to. It needs no Pi Roam to run.
{
  buildNpmPackage,
  esbuild,
  lib,
  makeWrapper,
  nodejs_26,
  pi-roam,
}:

buildNpmPackage {
  pname = "roam-cli";
  version = "0.1.0-${pi-roam.version}";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./package.json
      ./package-lock.json
      ./src
      ./test
    ];
  };

  nodejs = nodejs_26;
  npmDepsHash = "sha256-gVZEYOZyLAF/f5ki/i2BiPYlGtd6cPKFUD2IzZf39ms=";
  npmFlags = [ "--ignore-scripts" ];
  nativeBuildInputs = [
    esbuild
    makeWrapper
  ];

  buildPhase = ''
    runHook preBuild

    mkdir ../pi-roam
    tar -xzf ${pi-roam.libraries} -C ../pi-roam
    for library in pi-roam pi-durable; do
      ln -s "$(realpath ../pi-roam)/node_modules/@earendil-works/$library" node_modules/@earendil-works/
    done
    # Without its spaces the bundle names no path it was built from.
    esbuild src/main.ts --bundle --platform=node --format=esm --target=node26 \
      --minify-syntax --minify-whitespace --keep-names --legal-comments=none --outfile=roam.mjs \
      --banner:js='import { createRequire as __createRequire } from "node:module"; const require = __createRequire(import.meta.url);'

    runHook postBuild
  '';

  doCheck = true;
  checkPhase = ''
    runHook preCheck
    node --test "test/*.test.ts"
    runHook postCheck
  '';

  # The Pi CLI's parts read their themes from the package's folder.
  installPhase = ''
    runHook preInstall

    cli=node_modules/@earendil-works/pi-coding-agent
    themes=dist/modes/interactive/theme
    install -Dm644 roam.mjs "$out/lib/roam-cli/roam.mjs"
    install -Dm644 "$cli/package.json" "$out/lib/roam-cli/pi/package.json"
    install -Dm644 -t "$out/lib/roam-cli/pi/$themes" "$cli/$themes"/*.json
    makeWrapper ${lib.getExe nodejs_26} "$out/bin/roam" \
      --add-flags "--disable-warning=ExperimentalWarning $out/lib/roam-cli/roam.mjs" \
      --set PI_PACKAGE_DIR "$out/lib/roam-cli/pi"

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    "$out/bin/roam" --help > /dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = "Pi Roam's chats in a terminal, live";
    mainProgram = "roam";
    platforms = lib.platforms.linux;
  };
}
