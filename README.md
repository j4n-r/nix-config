# Nix Config

## Hosts

- `j4n-r-hmb`: Dev laptop
- `j4n-r-tp6`: Dev laptop
- `netcache`: Harmonia binary cache
- `hetzner`: Public server

## Upload to Netcache

```nu
let out = (nix build --no-link --print-out-paths .#nixosConfigurations.j4n-r-tp6.config.system.build.toplevel | str trim)
nix copy --to ssh://netcache $out
ssh root@netcache $"nix store sign --key-file /run/secrets/harmonia -r ($out)"
```

## Overview

```text
./
├── color-schemes/
│   └── rose-pine.yaml
├── flake.lock
├── flake.nix
├── .github/
│   └── workflows/
│       └── deploy.yml
├── .gitignore
├── home/
│   ├── base/
│   │   ├── amp.nix
│   │   ├── btop.nix
│   │   ├── cmd.nix
│   │   ├── default.nix
│   │   ├── direnv.nix
│   │   ├── fish.nix
│   │   ├── fonts.nix
│   │   ├── ghostty.nix
│   │   ├── git.nix
│   │   ├── nushell.nix
│   │   ├── pi-extensions/
│   │   ├── pi.nix
│   │   ├── spell-check.nix
│   │   ├── ssh.nix
│   │   ├── starship.nix
│   │   └── zathura.nix
│   └── linux/
│       ├── default.nix
│       ├── desktop_entries.nix
│       ├── dms.nix
│       ├── dms-plugins/
│       ├── gtk.nix
│       ├── herdr.nix
│       ├── hex.nix
│       └── niri.nix
├── hosts/
│   ├── hetzner/
│   │   ├── default.nix
│   │   ├── deploy.nix
│   │   ├── disk-config.nix
│   │   ├── secrets.yaml
│   │   ├── tulsi.nix
│   │   └── tulsi-otlp.alloy
│   ├── j4n-r-hmb/
│   │   ├── default.nix
│   │   ├── hardware-configuration.nix
│   │   └── home.nix
│   ├── j4n-r-tp6/
│   │   ├── default.nix
│   │   └── hardware-configuration.nix
│   └── netcache/
│       ├── default.nix
│       ├── disk-config.nix
│       └── secrets.yaml
├── icons/
├── modules/
│   ├── base.nix
│   ├── dev.nix
│   ├── laptop.nix
│   └── nixos/
│       ├── ai.nix
│       ├── alloy.nix
│       ├── base.nix
│       ├── desktop.nix
│       ├── dux-edit.nix
│       └── git-signing.nix
├── other.md
├── README.md
├── scripts/
│   └── linux/
│       ├── alternate_quotes.sh
│       ├── amp-desktop-diag.sh
│       └── copy_bitwarden_pub_ssh.sh
├── secrets/
│   ├── git-signing-key.yaml
│   ├── home-assistant.yaml
│   └── toggl.yaml
├── .sops.yaml
└── wallpapers/
```
