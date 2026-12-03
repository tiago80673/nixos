# Spotify as a user Flatpak, themed imperatively with spicetify.
# Not spicetify-nix: that patches Spotify at build time into the read-only
# store, so themes can't be switched at runtime (Marketplace can't install).
# Here Nix provides the pieces; which theme is active is state, picked from
# the Marketplace page in Spotify or with `spicetify config` + `spicetify apply`.
# spicetify's own state lives in ~/.config/spicetify (config-xpui.ini, Themes).
#
# One-time setup (new machine / wiped ~/.config), after logging into Spotify once:
#   spicetify config custom_apps marketplace inject_css 1 replace_colors 1 current_theme marketplace
#   systemctl --user start spicetify-apply
# If it breaks: `journalctl --user -u spicetify-apply`; `spicetify restore` gets
# vanilla Spotify back; `flatpak mask --user com.spotify.Client` holds updates.
{
	config,
	pkgs,
	...
}:
let
	spicetify = pkgs.unstable.spicetify-cli;
	home = config.home.homeDirectory;
	# Flatpak keeps Spotify's prefs here; spicetify only auto-detects the
	# native ~/.config/spotify/prefs. The file appears after the first login.
	prefs = "${home}/.var/app/com.spotify.Client/config/spotify/prefs";
	# Swapped to a new deployment on every Spotify update, wiping the patch.
	spotifyActive = "${home}/.local/share/flatpak/app/com.spotify.Client/x86_64/stable/active";

	marketplaceVersion = "1.0.12";
	marketplace = pkgs.fetchzip {
		url = "https://github.com/spicetify/marketplace/releases/download/v${marketplaceVersion}/marketplace.zip";
		hash = "sha256-Qf6jK4lR/A2/LHrXywz/agZn4sDROhY3EwxLRmUeLCY=";
	};
	# Placeholder theme the Marketplace injects its themes' colors into
	marketplaceColors = pkgs.fetchurl {
		url = "https://raw.githubusercontent.com/spicetify/marketplace/v${marketplaceVersion}/resources/color.ini";
		hash = "sha256-gCyD9Pgi6yVPYO806oxT6p2XiJueiGrFMuQpU7lUj7I=";
	};

	# A Spotify update ships unpatched files, so `backup` takes a fresh backup
	# and `apply` re-patches. -q answers prompts, -n doesn't launch Spotify.
	spicetifyApply = pkgs.writeShellApplication {
		name = "spicetify-apply";
		runtimeInputs = [ spicetify ];
		text = ''
			spicetify -q config prefs_path "${prefs}"
			spicetify -q -n backup apply
		'';
	};
in
{
	# User install: spicetify must write into Spotify's files, which a system
	# install (/var/lib/flatpak) only allows after chmod-ing them.
	services.flatpak.packages = [ "com.spotify.Client" ];

	home.packages = [ spicetify ];

	xdg.configFile = {
		"spicetify/CustomApps/marketplace".source = marketplace;
		"spicetify/Themes/marketplace/color.ini".source = marketplaceColors;
	};

	systemd.user.services.spicetify-apply = {
		Unit.Description = "Re-apply spicetify to the Spotify Flatpak";
		Service = {
			Type = "oneshot";
			# Spotify hasn't been logged into yet: nothing to patch
			ExecCondition = "${pkgs.coreutils}/bin/test -f ${prefs}";
			ExecStart = "${spicetifyApply}/bin/spicetify-apply";
		};
	};
	systemd.user.paths.spicetify-apply = {
		Unit.Description = "Watch for Spotify Flatpak updates";
		Path.PathChanged = spotifyActive;
		Install.WantedBy = [ "default.target" ];
	};
}
