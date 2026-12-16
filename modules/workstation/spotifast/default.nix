# Spotifast: native Spotify client (Rust/egui/librespot, Premium only).
# https://spotifast.rocks  Theming is colours only: palette JSON files in
# ~/.config/spotifast/themes, picked in Settings -> Appearance -> Theme
# (listed by filename). Slots: https://spotifast.rocks/settings-and-files/#custom-themes
# settings.json (incl. the chosen theme) stays app-managed state.
{
	config,
	lib,
	pkgs,
	...
}:
{
	# Unstable: 26.11 ships 0.17.1, and Soloist playback on NixOS needs >= 0.17.3.
	# Soloist only uses its PipeWire driver if it finds client.conf in
	# /usr/share/pipewire, /etc/pipewire or $PIPEWIRE_CONFIG_DIR (none exist on
	# NixOS), else it falls back to PulseAudio and ignores the "Soloist
	# processing" sink, so EQ, balance and the visualizer get no audio.
	# Drop this wrapper once NixOS/nixpkgs#603316 reaches nixos-unstable.
	home.packages = [
		(pkgs.symlinkJoin {
			name = "spotifast-${pkgs.unstable.spotifast.version}";
			paths = [ pkgs.unstable.spotifast ];
			nativeBuildInputs = [ pkgs.makeWrapper ];
			postBuild = ''
				wrapProgram $out/bin/spotifast \
					--set PIPEWIRE_CONFIG_DIR ${pkgs.unstable.pipewire}/share/pipewire
			'';
		})
	];

	# Spotifast ignores symlinks in the themes folder, so the palettes in
	# ./themes are copied (not linked like xdg.configFile would). Re-copied on
	# every switch; its own built-in palettes there are left alone.
	home.activation.spotifastThemes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
		run mkdir -p "${config.xdg.configHome}/spotifast/themes"
		run install -m644 ${./themes}/*.json "${config.xdg.configHome}/spotifast/themes/"
	'';
}
