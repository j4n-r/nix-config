{
  description = "NixOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    emacs-overlay = {
      url = "github:nix-community/emacs-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zig-overlay.url = "github:mitchellh/zig-overlay";
    dms = {
      url = "github:duxlabs-dev/dux-shell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dms-plugin-registry = {
      url = "github:duxlabs-dev/dux-plugin-registry";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dux-greeter = {
      url = "github:duxlabs-dev/dux-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.dux-qt-runtime.follows = "dms/dux-qt-runtime";
    };
    dux-files = {
      url = "github:duxlabs-dev/dux-files";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.dux-qt-runtime.follows = "dms/dux-qt-runtime";
    };
    dux-edit = {
      url = "github:duxlabs-dev/dux-edit";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.dux-qt-runtime.follows = "dms/dux-qt-runtime";
    };
    dux-calendar = {
      url = "github:duxlabs-dev/dux-calendar";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.dux-qt-runtime.follows = "dms/dux-qt-runtime";
    };
    dux-search = {
      url = "github:duxlabs-dev/dux-search";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    dux-gop = {
      url = "github:duxlabs-dev/dux-gop";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "github:epireyn/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
    };
    hex = {
      url = "github:anomalyco/hex/v3.8.1";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
      inputs.home-manager.follows = "home-manager";
    };
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Pull-based deploys: hetzner polls the `deploy` branch and switches itself.
    comin = {
      url = "github:nlewo/comin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    roc-overlay = {
      url = "github:roc-lang/roc-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Private modules (work hosts and endpoints); fetching it needs SSH access to GitHub.
    nix-private.url = "git+ssh://git@github.com/j4n-r/nix-private";
    # Tulsi pins its own Go toolchain through nixpkgs.
    tulsi.url = "git+ssh://git@github.com/j4n-r/tulsi.git";
    helium = {
      url = "github:amaanq/helium-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Paseo pins its own nixpkgs so its npmDepsHash matches its lockfile.
    paseo.url = "github:getpaseo/paseo";
  };
  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      sops-nix,
      deploy-rs,
      ...
    }:
    let
      mkLaptop =
        host:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            host
            ./modules/laptop.nix
            home-manager.nixosModules.home-manager
            sops-nix.nixosModules.sops
          ];
        };
    in
    {
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt;

      nixosConfigurations = {
        j4n-r-hmb = mkLaptop ./hosts/j4n-r-hmb;
        j4n-r-tp6 = mkLaptop ./hosts/j4n-r-tp6;
        netcache = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            inputs.disko.nixosModules.disko
            sops-nix.nixosModules.sops
            ./hosts/netcache
          ];
        };
        hetzner = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            inputs.disko.nixosModules.disko
            sops-nix.nixosModules.sops
            ./hosts/hetzner
          ];
        };
      };
      deploy.nodes.netcache = {
        hostname = "netcache";
        sshUser = "root";
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations.netcache;
        };
      };
      # aarch64 server: the x86 laptop cannot build it, so the server builds its own closure.
      deploy.nodes.hetzner = {
        hostname = "91.99.52.144";
        sshUser = "root";
        remoteBuild = true;
        profiles.system = {
          user = "root";
          path = deploy-rs.lib.aarch64-linux.activate.nixos self.nixosConfigurations.hetzner;
        };
      };

      # Each system checks only the nodes it can build.
      checks = builtins.mapAttrs (
        system: deployLib:
        deployLib.deployChecks (
          self.deploy
          // {
            nodes = nixpkgs.lib.filterAttrs (
              _: node: node.profiles.system.path.system == system
            ) self.deploy.nodes;
          }
        )
      ) deploy-rs.lib;
    };
}
