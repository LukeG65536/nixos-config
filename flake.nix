{
  description = "My NixOS config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-26.05";
    # Frozen nixpkgs, pinned to a full commit so `nix flake update` never moves
    # it. Only used to build darktable-nightly and its ONNX Runtime, so the
    # ~20 min darktable build isn't redone on every nixpkgs bump.
    nixpkgs-frozen.url = "github:NixOS/nixpkgs/a349d4b3ce421fa2a68b233bf13609665ebf0884";
    darktable-nightly = {
      url = "git+https://github.com/darktable-org/darktable?dir=packaging/nix&ref=master&submodules=1";
      inputs.nixpkgs.follows = "nixpkgs-frozen";
    };
    llama-cpp.url = "github:ggml-org/llama.cpp";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dankMaterialShell = {
      url = "github:AvengeMedia/DankMaterialShell";
      inputs.nixpkgs.follows = "nixpkgs";
      # inputs.nixpkgs.follows = "nixpkgs-stable";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-flatpak = {
      url = "github:gmodena/nix-flatpak";
    };

    nixos-hardware = {
      url = "github:NixOS/nixos-hardware";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-minecraft = {
      url = "github:Infinidoge/nix-minecraft";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yazelix = {
      url = "github:Yazelix/nova/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-stable, home-manager, dankMaterialShell, zen-browser, nix-flatpak, nixos-hardware, yazelix, antigravity-nix, ... }@inputs: {
    nixosConfigurations = {
      pc = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./common.nix
          ./hosts/pc/configuration.nix
          nix-flatpak.nixosModules.nix-flatpak

          {
            environment.systemPackages = [
              antigravity-nix.packages.x86_64-linux.default
              antigravity-nix.packages.x86_64-linux.google-antigravity-ide
              antigravity-nix.packages.x86_64-linux.google-antigravity-cli
            ];
          }
                    
          home-manager.nixosModules.home-manager          
          {
            home-manager.backupFileExtension = "backup";
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.duffy = ./home/default.nix;
          }
        ];
      };

      asus = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./common.nix
          ./hosts/asus/configuration.nix
          ./hosts/asus/mc.nix
          nix-flatpak.nixosModules.nix-flatpak          
          inputs.nix-minecraft.nixosModules.minecraft-servers
          { nixpkgs.overlays = [ inputs.nix-minecraft.overlay ]; }

          {
            environment.systemPackages = [
              antigravity-nix.packages.x86_64-linux.default # Base App
              antigravity-nix.packages.x86_64-linux.google-antigravity-ide # IDE
              antigravity-nix.packages.x86_64-linux.google-antigravity-cli # CLI
            ];
          }
          
          home-manager.nixosModules.home-manager
          {
            home-manager.backupFileExtension = "backup";
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.duffy = ./home/default.nix;
          }
        ];
      };

      framework = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./common.nix
          nixos-hardware.nixosModules.framework-intel-core-ultra-series3
          ./hosts/framework/configuration.nix
          nix-flatpak.nixosModules.nix-flatpak
          home-manager.nixosModules.home-manager
          {
            home-manager.backupFileExtension = "backup";
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.duffy = ./home/default.nix;
          }
        ];
      };

      live-env = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./common.nix
          ./hosts/live-env/configuration.nix
          nix-flatpak.nixosModules.nix-flatpak
          home-manager.nixosModules.home-manager
          {
            home-manager.backupFileExtension = "backup";
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.users.duffy = ./home/default.nix;
          }
        ];
      };
    };
    homeConfigurations = {
      isengard = home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
        extraSpecialArgs = { inherit inputs; };
        modules = [
          ./home/cli.nix
          { nixpkgs.config.allowUnfree = true; }
          {
            home.username = "luke_gottschall";
            home.homeDirectory = "/home/m10960618";
            home.stateVersion = "25.05";
          }
        ];
      };
    };
  };
}
