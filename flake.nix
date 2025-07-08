{
  description = "Nixos config flake";
     
  inputs = {
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-newest.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs-24-05.url = "github:nixos/nixpkgs/nixos-24.05";
    nixpkgs-25-05.url = "github:nixos/nixpkgs/nixos-25.05";
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    nix-on-droid = {
      url = "github:nix-community/nix-on-droid/release-24.05";
      inputs.nixpkgs.follows = "nixpkgs-24-05";
      inputs.home-manager.follows = "home-manager";
    };

    hyprland = {
      url = "github:hyprwm/Hyprland";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    nixos-hardware.url = "github:yukkop/nixos-hardware";

    nixvim = {
      url = "github:nix-community/nixvim/nixos-25.05";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };

    # privat repo
    # FIXME starter system in neverlate repo
    neverlate.url = "git+ssh://github/yukkop/neverlate.git?shallow=1";
    
    # util packages
    hectic-util = {
      url = "github:hectic-lab/util.nix";
      inputs.nixpkgs.follows = "nixpkgs-25-05";
    };
  };

  outputs = {self, nixos-wsl, nix-on-droid, nixpkgs-24-05, nixpkgs-25-05,nixpkgs-unstable, deploy-rs, ...}@inputs: 
  let
    flakeRootPath = ./.;
  
    # Generates outputs for all systems below
    forAllSystems = nixpkgs-unstable.lib.genAttrs systems;
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
  in {
      lib = import ./lib {
        inherit self inputs;
        flake = flakeRootPath;
        lib = nixpkgs-unstable.lib;
      };

      overlays = import ./overlay { lib = nixpkgs-unstable.lib; };
      
      legacyPackages = forAllSystems (system: import nixpkgs-unstable {
        inherit system;
        overlays = [ /* self.overlays.default */ ];
        config = self.lib.defaultConfig nixpkgs-unstable;
      });

      nixosModules = {
        infrastructure = self.lib.readModulesRecursive ./module/infrastructure;
	environment = {
	  module = import ./module/environment/module.nix;
	  common = self.lib.readModulesRecursive ./module/environment/common;
	  preset = self.lib.readModulesRecursive ./module/environment/preset // {
	    user.module = import ./module/environment/user/module/module.nix; 
	  };
	};
      };

      nixOnDroidConfigurations.default = nix-on-droid.lib.nixOnDroidConfiguration {
        pkgs = import nixpkgs-24-05 {
	  allowUnfree = true;
	};
        modules = [ ./system/tablet.nix ];
        extraSpecialArgs = {
          inherit inputs flakeRootPath;
          outputs = self;
          nixosModules = self.nixosModules;
	  configType = "nix-on-droid";
        };
      };

      # CRITICAL: if you try install unfree package wthout
      # config = { allowUnfree = true; };
      # this string, it will return strange unreadble error
      # allowing unfree in any another place does not fix it
      nixosConfigurations = let 
        mkNixosConfiguration = self.lib.mkNixosConfiguration ./.;
      in builtins.listToAttrs [
        (mkNixosConfiguration nixpkgs-25-05 "home" {
          config = { 
	    allowUnfree = true;
	    nvidia.acceptLicense = true;
	  };
          system = "x86_64-linux";
          specialArgs = {
            inherit inputs flakeRootPath;
            outputs = self;
            nixosModules = self.nixosModules;
	    configType = "nixos";
          };
        })
        #(let
	#  name = "neverlate";
	#  system = "x86_64-linux";
	#  nixpkgs = nixpkgs-24-05;
        #  config = { 
	#    allowUnfree = true;
	#  };
	#in
	#{
        #  inherit name;
        #  value = nixpkgs.lib.nixosSystem {
	#    pkgs = import nixpkgs {
        #      inherit system config;
        #    };
        #    modules = [
        #      { networking.hostName = "${name}"; }
	#      # SAFETY: somehow this module cannot be imported to another module
	#      # strange `infity recursion` error
	#      inputs.neverlate.nixosModules.${system}.default
	#      ./system/${name}.nix
	#      #./system/test.nix
        #    ];
        #    specialArgs = {
        #      inherit inputs;
        #      outputs = self;
        #      nixosModules = self.nixosModules;
	#      configType = "nixos";
	#    };
	#  };
	#})
        (let
	  system = "x86_64-linux";
	in
	mkNixosConfiguration nixpkgs-25-05 "neverlate" {
	  inherit system;
          config = { 
	    allowUnfree = true;
	  };
          modules = [
	    inputs.neverlate.nixosModules.${system}.default
	  ];
          specialArgs = {
            inherit inputs flakeRootPath;
            outputs = self;
            nixosModules = self.nixosModules;
	    configType = "nixos";
          };
        })
        (mkNixosConfiguration nixpkgs-25-05 "wsl" {
          config = { 
	    allowUnfree = true;
	  };
          system = "x86_64-linux";
	  modules = [
	    nixos-wsl.nixosModules.default {
              system.stateVersion = "25.05";
	      wsl.enable = true;
	    }
	  ];
          specialArgs = {
            inherit inputs flakeRootPath;
            outputs = self;
            nixosModules = self.nixosModules;
	    configType = "nixos-wsl";
          };
        })
      ];

      # --- Deployments
      # nix run nixpkgs#deploy-rs -- -s --remote-build .#tenix.system -- --verbose
      deploy.nodes.tenix = let
        inherit (self.nixosConfigurations.tenix.config.nixpkgs) system;
      in {
        hostname = "tenix";
        fastConnection = true;
        profilesOrder = [ "system" ];
        #sshOpts = [ ];
        profiles."system" = {
          sshUser = "root";
          path = deploy-rs.lib.${system}.activate.nixos
            self.nixosConfigurations.tenix;
          user = "root";
        };
      };

      deploy.nodes.neverlate = let
        inherit (self.nixosConfigurations.neverlate.config.nixpkgs) system;
      in {
        hostname = "neverlate";
        fastConnection = true;
        profilesOrder = [ "system" ];
        #sshOpts = [ ];
        profiles."system" = {
          sshUser = "root";
          path = deploy-rs.lib.${system}.activate.nixos
            self.nixosConfigurations.neverlate;
          user = "root";
        };
      };

      deploy.nodes.ariadne = let
        inherit (self.nixosConfigurations.ariadne.config.nixpkgs) system;
      in {
        hostname = "ariadne";
        fastConnection = true;
        profilesOrder = [ "ariadne" ];
        #sshOpts = [ ];
        profiles."system" = {
          sshUser = "root";
          path = deploy-rs.lib.${system}.activate.nixos
            self.nixosConfigurations.ariadne;
          user = "root";
        };
      };
    };
}
