# Tiling sessions (Hyprland, niri) next to GNOME, both using the Noctalia shell
# for bar, control center (wifi/bt/power profile/battery), launcher,
# notifications, OSDs, lock screen, idle, polkit prompts and screenshots.
# Pick the session from the gear icon on the GDM login screen.
{
	inputs,
	pkgs,
	...
}:
{
	programs.hyprland.enable = true;
	programs.niri.enable = true;

	# Services behind Noctalia's control center. GNOME already turns these on,
	# but set them here so the tiling sessions keep working without GNOME.
	services.upower.enable = true;
	services.power-profiles-daemon.enable = true;

	# Prebuilt noctalia binaries (see the noctalia input in flake.nix).
	# Only takes effect after the first switch, so the first build compiles it.
	nix.settings = {
		extra-substituters = [ "https://noctalia.cachix.org" ];
		extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
	};

	environment.systemPackages = with pkgs; [
		playerctl # media keys
		xwayland-satellite # X11 apps under niri (picked up automatically)
	];

	home-manager.users.tiagoc = {
		imports = [
			inputs.noctalia.homeModules.default
			./noctalia.nix
			./hyprland.nix
			./niri.nix
		];
		# gnome.nix's HM xdg.portal points NIX_XDG_DESKTOP_PORTAL_DIR at the user
		# profile, so only backends listed in HM are visible. niri/hyprland portal
		# configs fall back to gtk for Inhibit (apps like Stremio keeping the screen
		# awake during video), Access and Notification.
		xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
		# Local patch: location.saved_addresses + a switcher in the control-center
		# Weather tab (offered upstream). Patching means building noctalia locally
		# instead of using cachix; drop this once upstream ships the feature. If an
		# input update makes the patch fail to apply, regenerate it on the new rev.
		# Source: ~/claude-debug/desktopEnv/noctalia-src, branch feat/weather-saved-locations.
		programs.noctalia.package =
			inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
				patches = (old.patches or [ ]) ++ [ ./noctalia-weather-saved-locations.patch ];
			});
	};
}
