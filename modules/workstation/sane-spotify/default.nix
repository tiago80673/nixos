# sane-spotify: a frozen snapshot of the spicetify setup tuned in the Flatpak
# (see ../spotify.nix). Built with spicetify-nix, so theme, extensions and
# snippets are baked into the read-only store: no Marketplace, nothing to
# change at runtime. Keep experimenting in the Flatpak, then copy what you
# like into here. Options: https://gerg-l.github.io/spicetify-nix/options.html
#
# Runs alongside the Flatpak with its own login/settings (~/.config/spotify),
# launched as `sane-spotify` / "Spotify (sane)".
{
	inputs,
	pkgs,
	...
}:
let
	spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};

	spiced = inputs.spicetify-nix.lib.mkSpicetify pkgs {
		# Same versions as the Flatpak setup: spicetify must support the Spotify
		# it patches, and spicetify-nix's themes/extensions track the latest.
		spotifyPackage = pkgs.unstable.spotify;
		spicetifyPackage = pkgs.unstable.spicetify-cli;

		theme = spicePkgs.themes.blossom;
		colorScheme = "dark";

		enabledExtensions = with spicePkgs.extensions; [
			# Not actually frozen: a loader that fetches the latest code from
			# api.spicylyrics.org on every launch (needs network).
			spicyLyrics
			hidePodcasts
			shuffle # shuffle+
			keyboardShortcut
			coverAmbience
		];

		# Order matters where rules tie: same order the Marketplace applied them.
		enabledSnippets = map (name: builtins.readFile ./snippets/${name}.css) [
			"remove-liked-and-episodes-icon"
			"remove-browse-button"
			"modern-scrollbar"
			"hide-audiobooks-button"
			"hide-whats-new-button"
			"hide-podcast-button"
			"declutter-now-playing-bar"
			"new-hover-panels-blossom-compatible"
			"remove-top-space-blossom"
			"big-round-cover"
			"remove-top-gradient"
		];
	};

	# Only expose it under its own name, so it doesn't shadow `spotify` or
	# look identical to the Flatpak in the launcher.
	sane-spotify = pkgs.runCommand "sane-spotify" { } ''
		mkdir -p $out/bin $out/share/applications
		ln -s ${spiced}/bin/spotify $out/bin/sane-spotify
		ln -s ${spiced}/share/icons $out/share/icons
		sed -e 's/^Name=.*/Name=Spotify (sane)/' \
			-e 's|^Exec=spotify|Exec=sane-spotify|' \
			-e 's|^TryExec=spotify|TryExec=sane-spotify|' \
			${spiced}/share/applications/spotify.desktop \
			> $out/share/applications/sane-spotify.desktop
	'';
in
{
	home.packages = [ sane-spotify ];
}
