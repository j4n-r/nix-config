{
  pkgs,
  inputs,
  ...
}:
{
  nixpkgs.config.android_sdk.accept_license = true;

  environment.systemPackages = with pkgs; [
    cachix
    (
      (emacs-unstable.override {
        withNativeCompilation = true;
      }).pkgs.withPackages
        (epkgs: [
          epkgs.vterm
          epkgs.jinx
          epkgs.pdf-tools
          epkgs.lsp-grammarly
        ])
    )
    zigpkgs.master
    qemu

    pkg-config
    nodejs
    devenv
    tokei
    comrak

    gcc
    clang
    libclang
    llvm
    lld
    cmake
    ninja

    jujutsu

    pandoc

    nixd
    nixfmt

    deploy-rs

    basedpyright
    uv
    (python3.withPackages (
      python-pkgs: with python-pkgs; [
        pandas
        ruff
        numpy
        requests
        debugpy
      ]
    ))

    lazygit
    tree-sitter

    go
    gopls

    openssl

    lua-language-server # Neovim config

    typst
    tinymist
    postgresql_17

  ];

}
