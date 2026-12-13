{
  buildGo127Module,
  fetchurl,
  qt6,
  duxQtBase,
}:

buildGo127Module (finalAttrs: {
  pname = "dux-edit";
  version = "0.2.3";
  src = fetchurl {
    url = "https://github.com/duxlabs-dev/dux-edit/releases/download/v${finalAttrs.version}/dux-edit-${finalAttrs.version}.tar.gz";
    hash = "sha256-64ufvsT2JjK/2iWip9oei0mA22NVhcgYDHTD09k4o9I=";
  };

  modRoot = "core";
  vendorHash = null;
  env.CGO_ENABLED = 0;
  subPackages = [ "cmd/dux-edit" ];
  postPatch = "make -C core sync-shell";
  tags = [ "withshell" ];
  ldflags = [ "-X main.Version=${finalAttrs.version}" ];

  nativeBuildInputs = [ qt6.wrapQtAppsHook ];
  buildInputs = [
    qt6.qtdeclarative
    qt6.qtsvg
  ];
  qtWrapperArgs = [
    "--prefix"
    "LD_LIBRARY_PATH"
    ":"
    "${duxQtBase}/lib"
  ];

  postInstall = ''
    install -Dm644 ../assets/dev.duxlabs.edit.desktop -t $out/share/applications
    install -Dm644 ../assets/dev.duxlabs.edit.svg -t $out/share/icons/hicolor/scalable/apps
  '';
})
