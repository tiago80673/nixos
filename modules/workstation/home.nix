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
		./htop.nix
		./spotify.nix
		./sane-spotify
		./spotifast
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
				claude-monitor
				nodejs # for `npx skills` (skills.sh CLI); skills install imperatively to ~/.claude/skills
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

	# settings.json is kept OUT of the nix store (mkOutOfStoreSymlink) so it
	# stays writable: Claude Code's interactive changes (/config, /model,
	# plugins) still persist, and the file is git-tracked in the repo.
	# Key reason it lives here: cleanupPeriodDays. Claude Code defaults to
	# deleting session transcripts under ~/.claude/projects after 30 days;
	# 3650 keeps them ~forever. (A default reset once wiped old chats.)
	# Linked via activation instead of home.file + mkOutOfStoreSymlink: that
	# produces a 2-hop chain through the read-only store, and Claude Code only
	# resolves one hop before writing its temp file -> EROFS on /effort, /model.
	# https://github.com/anthropics/claude-code/issues/78162
	home.activation.claudeSettingsLink =
		config.lib.dag.entryAfter [ "linkGeneration" ] ''
			run mkdir -p "$HOME/.claude"
			run ln -sfn $VERBOSE_ARG \
				"$HOME/nixos/dots/claude/settings.json" "$HOME/.claude/settings.json"
		'';

	# latexmk (also used by vimtex): keep aux/log/etc. in build/ so project
	# dirs only hold the .tex and the PDF. Engine ($pdf_mode) stays per project.
	xdg.configFile."latexmk/latexmkrc".text = ''
		$aux_dir = 'build';
		$out_dir = '.';
	'';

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
	# GitHub CLI (the login lives in ~/.config/gh/hosts.yml, outside the store)
	programs.gh = {
		enable = true;
		settings.git_protocol = "ssh";
	};
  };
}
