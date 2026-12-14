# Noctalia v5. Docs: https://docs.noctalia.dev/noctalia/configuration/
# These are defaults: changes made in Noctalia's Settings window are saved to
# ~/.local/state/noctalia/settings.toml and win over this file.
# Started by each compositor (exec-once / spawn-at-startup), not by systemd:
# a graphical-session.target service would also start it inside GNOME.
{
	programs.noctalia = {
		enable = true;
		settings = {
			theme.mode = "dark";
			# Picker/rotation source; the default (~/Pictures) is full of screenshots
			wallpaper.directory = "/home/tiagoc/Pictures/Wallpapers";
			# Nothing else answers polkit prompts outside GNOME
			# (mounting disks, NetworkManager, virt-manager...).
			shell.polkit_agent = true;
			# Places to switch weather between from the ⋮ next to the location
			# name in clock -> Weather (needs the local patch in default.nix).
			# Each string is geocoded as-is, like `location.address`.
			location.saved_addresses = [
				"Lisbon, Portugal"
				"Meco, Sesimbra, Portugal"
				"Sesimbra, Portugal"
			];
			# Lock -> screen off -> suspend. Lid close / suspend always locks first
			# (lockscreen.lock_before_suspend defaults to true).
			idle.behavior = {
				lock = {
					action = "lock";
					timeout = 300;
				};
				screen-off = {
					action = "screen_off";
					timeout = 330;
				};
				suspend = {
					action = "lock_and_suspend";
					timeout = 1200;
				};
			};
		};
	};
}
