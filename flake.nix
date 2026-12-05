{
  description = "System flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable-small";
    nixpkgs-sable-desktop.url = "github:NixOS/nixpkgs?ref=pull/573087/head";
    nixpkgs-xr.url = "github:nix-community/nixpkgs-xr";
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    spicetify-nix.url = "github:Gerg-L/spicetify-nix";
    spicetify-nix.inputs.nixpkgs.follows = "nixpkgs";
    parsecgaming.url = "github:DarthPJB/parsec-gaming-nix";
    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";
    eacnix.url = "github:samos667/eacnix";
    minecraft-plymouth.url = "github:nikp123/minecraft-plymouth-theme";
    minegrub-theme.url = "github:Lxtharia/minegrub-theme";
    minesddm = {
      url = "github:Davi-S/sddm-theme-minesddm";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    helium = {
      url = "github:schembriaiden/helium-browser-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    orion-browser.url = "github:dokokitsune/orion-browser-flake";
    ngi.url = "github:ngi-nix/ngipkgs";
    nix-alien.url = "github:thiagokokada/nix-alien";
    #nixgl.url = "github:nix-community/nixGL";
    nvidia-patch = {
      url = "github:icewind1991/nvidia-patch-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-sable-desktop,
      nixpkgs-xr,
      home-manager,
      spicetify-nix,
      parsecgaming,
      nix-flatpak,
      nix-cachyos-kernel,
      eacnix,
      minecraft-plymouth,
      minegrub-theme,
      minesddm,
      helium,
      orion-browser,
      ngi,
      nix-alien,
      #nixgl,
      nvidia-patch,
    }@inputs:
    {
      nixosConfigurations = {
        mayabox = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            (
              { pkgs, ... }:
              {
                nixpkgs.overlays = [
                  nix-cachyos-kernel.overlay
                  ngi.overlays.default
                  #nixgl.overlay
                  nvidia-patch.overlays.default
                  (final: prev: {
                    easyanticheat_eos = final.stdenv.mkDerivation (finalAttrs: {
                      pname = "easyanticheat_eos";
                      version = "0-unstable-2026-12-03";

                      src = final.fetchurl {
                        url = "https://modules-cdn.eac-prod.on.epicgames.com/service/linux_x64/easyanticheat_eos_setup";
                        hash = "sha256-98oWSxibiBl+2KcEG65UMQ9R2FntJoU8g3A+G+jUWAw=";
                      };

                      dontUnpack = true;
                      nativeBuildInputs = [ final.autoPatchelfHook ];
                      buildInputs = [
                        (final.lib.getLib final.systemdMinimal)
                        final.libgcc
                      ];

                      installPhase = ''
                        install -Dm555 ${finalAttrs.src} $out/bin/easyanticheat_eos
                      '';

                      meta = {
                        description = "Easy Anti-Cheat (Epic Online Services) Linux v2 service";
                        homepage = "https://easy.ac";
                        license = final.lib.licenses.unfree;
                        mainProgram = "easyanticheat_eos";
                        platforms = [ "x86_64-linux" ];
                      };
                    });
                  })
                ];
                boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-lts-lto;
              }
            )
            eacnix.nixosModules.default
            ./hosts/mayabox/configuration.nix
            nixpkgs-xr.nixosModules.nixpkgs-xr
            home-manager.nixosModules.home-manager
            spicetify-nix.nixosModules.default
            nix-flatpak.nixosModules.nix-flatpak
            "${ngi}/projects/Servo/module.nix"
            minecraft-plymouth.nixosModules.default
            minegrub-theme.nixosModules.default
          ];
        };
        mayabook = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/mayabook/configuration.nix
            home-manager.nixosModules.home-manager
            spicetify-nix.nixosModules.default
            minecraft-plymouth.nixosModules.default
          ];
        };
      };
    };
}
