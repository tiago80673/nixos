{
  inputs = {
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
   nixvim = {
      url = "github:nix-community/nixvim";
      # inputs.nixpkgs.follows = "nixpkgs";
    };
    nur = {
      url = "github:nix-community/NUR";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
	# qt5 has been flagged as unmaintained and insecure, so we must explicitly
    # permit its usage to run Stremio. However, since insecure packages are not
    # built by Hydra once marked with known vulnerabilities, we use a pinned,
    # older nixpkgs revision from before that change. This ensures Hydra can
    # provide prebuilt binaries, since building qt5 locally is too heavy.
    nixpkgs-for-stremio.url = "nixpkgs/release-24.11";

	claude-code.url = "github:sadjow/claude-code-nix";

	nix-index-database.url = "github:nix-community/nix-index-database";
	nix-index-database.inputs.nixpkgs.follows = "nixpkgs";
	nix-flatpak = {
			url = "github:gmodena/nix-flatpak/?ref=latest";
			# inputs.nixpkgs.follows = "nixpkgs"; # flatkpak doesnt have nixpkgs so override fails. but how could flatkpak not have nixpkgs?
		};
	xremap-flake.url = "github:xremap/nix-flake";
	# Noctalia v5 shell (bar, control center, launcher, notifications, lock, screenshots).
	# Not in nixos-26.05. The `cachix` branch always points at a commit that is
	# already on noctalia.cachix.org; no `follows`, since overriding nixpkgs
	# changes the hash and causes cache misses.
	noctalia.url = "github:noctalia-dev/noctalia/cachix";
	# Builds sane-spotify: Spotify with spicetify baked in at build time.
	spicetify-nix = {
		url = "github:Gerg-L/spicetify-nix";
		inputs.nixpkgs.follows = "nixpkgs-unstable";
	};
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
	  nixpkgs-unstable,
	  nur,
	  nix-flatpak,
      ...
    }:
    let
        nixpkgsConfig = {
            allowUnfree = true;
        };

	desktopModules = [
	inputs.home-manager.nixosModules.home-manager
	{
		home-manager.useGlobalPkgs = true;
		home-manager.useUserPackages = true;
		# otherwise hm fails to write the configFile if a backup already exists
		# happens with firefox
		home-manager.overwriteBackup = true;
	}
	inputs.nix-index-database.nixosModules.default
	];

	pkgsUnstable = import nixpkgs-unstable {
		inherit system;
		config.allowUnfree = true;

	};
	overlay-unstable = final: prev: {
		unstable = pkgsUnstable;
	};

	overlay-myPkgs = final: prev: let
	  dirs = builtins.attrNames (builtins.readDir "${self}/pkgs");
	in
	  builtins.listToAttrs (map (name: {
		name = name;
		value = final.callPackage (self + "/pkgs/${name}") {};
	  }) dirs);

	system = "x86_64-linux";
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfree = true;
    };


    in
    {
	  #expose custom pkgs in /pkgs as outputs
	  packages.${system} = import ./pkgs { inherit pkgs; };

      nixosConfigurations.piupiu = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs system; };
        modules = [
          ./configuration.nix
		  # Adds the NUR overlay
		  nur.modules.nixos.default
		  nix-flatpak.nixosModules.nix-flatpak
          ({ config, pkgs, ... }: {
            nixpkgs = {
				config = nixpkgsConfig;
				overlays = [ 
					overlay-unstable 
					overlay-myPkgs
							];
			};
          })
        ] ++ desktopModules;
      };
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-rfc-style;
    };
}
