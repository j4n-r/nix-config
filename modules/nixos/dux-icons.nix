{
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule (finalAttrs: {
  pname = "dux-icons";
  version = "0.4.1";

  src = fetchFromGitHub {
    owner = "duxlabs-dev";
    repo = "dux-icons";
    tag = "v${finalAttrs.version}";
    hash = "sha256-pk7xG/0TcMDip2FcEYP6+FY/Q+8uKMUlZ1EWKPE0lpQ=";
  };

  vendorHash = null;
  env.CGO_ENABLED = 0;
  subPackages = [ "cmd/dux-icons" ];
  ldflags = [
    "-s"
    "-w"
  ];

  meta.mainProgram = "dux-icons";
})
