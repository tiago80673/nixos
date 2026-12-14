{
  inputs, 
  pkgs,
  system,
  ...
}:
{
  home-manager.backupFileExtension = "hm-backup";
  # Let HM modules take `inputs` as an argument (e.g. sane-spotify)
  home-manager.extraSpecialArgs = { inherit inputs; };
  home-manager.users.tiagoc = {config, ...}: {
    imports = [
        inputs.nixvim.homeModules.nixvim # importing nixvim options inside hm
        ./nixvim # configuring those options
        # user-scope flatpaks (~/.local/share/flatpak); system ones are in flatpak.nix
        inputs.nix-flatpak.homeManagerModules.nix-flatpak
		./firefox.nix
		./ncspot.nix
		./spotify.nix
		./sane-spotify
		./gnome.nix
		./shell/zsh.nix
		./kitty/kitty.nix
    ];

	programs.direnv = {
			enable = true;
			nix-direnv.enable = true;
			# silent = true;
			config = {
				global = {
					# trying to disable prints, seems broken
					log_filter="^$";
					log_format = "-";
					hide_env_diff = true;
				};
			};
		};
	home.packages = with pkgs; [
				# inputs.nixpkgs-for-stremio.legacyPackages.${pkgs.stdenv.hostPlatform.system}.stremio
				# pkgs.unstable.stremio-linux-shell
				vlc
				discord-phoenix # vendored in pkgs/ until nixpkgs#600743 lands
			];

	# Claude Code, managed declaratively so MCP servers can be registered here
	# instead of via the stateful `claude mcp add`.
	programs.claude-code = {
		enable = true;
		package = inputs.claude-code.packages.${system}.default;
		# mcp-nixos: lets Claude query real package/option/channel data
		# instead of hallucinating names. https://mcp-nixos.io/
		# From unstable: older releases hardcode search.nixos.org index
		# generations that Hydra retires, silently returning stale package data.
		mcpServers.nixos.command = "${pkgs.unstable.mcp-nixos}/bin/mcp-nixos";
	};

	home.file.".config/nixpkgs" = {
		# source = "${config.home.homeDirectory}/nixos/dots/nixpkgs"; #better but idk why not working
		source = ../../dots/.config/nixpkgs;
		recursive = true;
	};
    home.stateVersion = "24.11";
    nix.registry = {
    	nixpkgs.flake = inputs.nixpkgs;
		n.flake = inputs.nixpkgs; # alias for doing n#... instead of nixpkgs#...
		nixpkgs-unstable.flake = inputs.nixpkgs-unstable;
    };
    programs.git = {
	enable = true;
	settings.user = {
	name = "Tiago Caixinha";
	email = "tiago.caixinha@tecnico.ulisboa.pt";
			};
    };
  }; 
}
