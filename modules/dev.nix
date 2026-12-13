{ pkgs, unstable, ... }:
{
  nixpkgs.config.android_sdk.accept_license = true;

  environment.systemPackages = [
    pkgs.cachix
    pkgs.devenv
    pkgs.deploy-rs
    pkgs.nixd
    pkgs.nixfmt
    pkgs.nix-output-monitor
    pkgs.nix-tree
    pkgs.nvd

    unstable.zed-editor
    (
      (pkgs.emacs-unstable.override {
        withNativeCompilation = true;
      }).pkgs.withPackages
        (epkgs: [
          epkgs.vterm
          epkgs.jinx
          epkgs.pdf-tools
          epkgs.lsp-grammarly
        ])
    )
    pkgs.tree-sitter
    pkgs.lua-language-server
    pkgs.lazygit
    pkgs.jujutsu
    pkgs.tokei
    pkgs.qemu
    pkgs.postgresql_17

    pkgs.pkg-config
    pkgs.openssl
    pkgs.gcc
    pkgs.clang
    pkgs.libclang
    pkgs.llvm
    pkgs.lld
    pkgs.cmake
    pkgs.ninja

    pkgs.zigpkgs.master
    pkgs.rocpkgs.nightly
    pkgs.nodejs
    unstable.typescript
    pkgs.go
    pkgs.gopls

    unstable.cargo
    unstable.rustc
    unstable.rustfmt
    unstable.rust-analyzer
    unstable.clippy

    pkgs.basedpyright
    pkgs.uv
    (pkgs.python3.withPackages (py: [
      py.pandas
      py.ruff
      py.numpy
      py.requests
      py.debugpy
    ]))

    pkgs.comrak
    pkgs.pandoc
    pkgs.typst
    pkgs.tinymist
  ];
}
