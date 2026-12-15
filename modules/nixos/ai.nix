{
  inputs,
  pkgs,
  unstable,
  ...
}:
let
  agents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  environment.systemPackages = [
    agents.amp
    agents.amp-desktop
    agents.claude-code
    agents.claude-desktop
    agents.antigravity-cli
    unstable.opencode
    unstable.opencode-desktop
  ];
}
