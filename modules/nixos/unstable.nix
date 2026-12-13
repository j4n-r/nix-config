{ pkgs, inputs, ... }:
let
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config.allowUnfree = true;
    config.permittedInsecurePackages = [
      "firefox-esr-140-bin-unwrapped-140.17.0esr"
    ];
  };
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  environment.systemPackages = [
    # opencode_dev.packages.${pkgs.stdenv.hostPlatform.system}.default
    unstable.bitwarden-desktop
    unstable.protonmail-desktop
    unstable.proton-vpn
    unstable.opencode-desktop
    unstable.herdr
    unstable.typescript
    unstable.zed-editor

    unstable.cargo
    unstable.rustc
    unstable.rustfmt
    unstable.rust-analyzer
    unstable.clippy

    unstable.zotero

    pkgs.rocpkgs.nightly
  ]
  ++ (with llmAgents; [
    amp
    amp-desktop
    claude-code
    claude-desktop
    antigravity-cli

    # ... other tools
  ]);
}
