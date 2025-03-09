{
  description = "Nixos config flake";
     
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-24.11";

    hyprland = {
      url = "github:hyprwm/Hyprland";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-24.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs-24-11";
    };

    util = {
      url = "github:hectic-lab/util.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {self, util, ...}@inputs: 
    util.lib.forAllSystemsWithPkgs [] ({ system, pkgs, }:
    {
      config = {
        zsh = pkgs.callPackage ./config/zsh.nix {};
        nixvim = pkgs.callPackage ./config/nixvim.nix {};
        tmux = pkgs.callPackage ./config/tmux.nix {};
      }; 
    });
}
