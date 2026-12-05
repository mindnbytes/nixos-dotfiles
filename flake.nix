{
  description = "NixOS and Home Manager dotfiles";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    rex.url = "https://pkgs.superlogical.com/rex/nix/preview.tar.gz";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager-unstable = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      home-manager-unstable,
      nixos-wsl,
      ...
    }:
    let
      mkPkgs =
        nixpkgsInput: system:
        import nixpkgsInput {
          inherit system;
          # Uncomment if you need proprietary packages
          # config.allowUnfree = true;
        };
    in
    {
      nixosConfigurations.nixos-btw =
        let
          system = "x86_64-linux";
        in
        nixpkgs.lib.nixosSystem {
          system = system;
          specialArgs = {
            inherit inputs;
            pkgsUnstable = mkPkgs inputs.nixpkgs-unstable system;
          };

          modules = [
            ./hosts/nixos-btw/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";

              home-manager.extraSpecialArgs = {
                inherit inputs;
                pkgsUnstable = mkPkgs inputs.nixpkgs-unstable system;
              };

              home-manager.users.alex = import ./home/profiles/nixos-mini.nix;
            }
          ];
        };

      nixosConfigurations.nixos-wsl =
        let
          system = "x86_64-linux";
        in
        nixpkgs-unstable.lib.nixosSystem {
          system = system;
          specialArgs = {
            inherit inputs;
            pkgsUnstable = mkPkgs nixpkgs-unstable system;
          };

          modules = [
            nixos-wsl.nixosModules.default
            ./hosts/nixos-wsl/configuration.nix
            home-manager-unstable.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";

              home-manager.extraSpecialArgs = {
                inherit inputs;
                pkgsUnstable = mkPkgs nixpkgs-unstable system;
              };

              home-manager.users.alex = import ./home/profiles/nixos-wsl.nix;
            }
          ];
        };

      homeConfigurations.alex-macbook =
        let
          system = "aarch64-darwin";
        in
        home-manager.lib.homeManagerConfiguration {
          pkgs = mkPkgs nixpkgs system;

          extraSpecialArgs = {
            inherit inputs;
            pkgsUnstable = mkPkgs inputs.nixpkgs-unstable system;
          };

          modules = [
            ./home/profiles/macbook.nix
          ];
        };
    };
}
