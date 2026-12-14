# Hyprland session. Keybinds follow the GNOME ones where they overlap
# (Super+Shift+N moves to workspace N, Super+Shift+S screenshot,
# Super+Shift+Return terminal, Alt+Space play/pause, Super+Space layout).
# Noctalia-specific bits from https://docs.noctalia.dev/noctalia/compositor-settings/hyprland/
{ lib, ... }:
let
	ipc = "noctalia msg";
	noctaliaLayers = "^noctalia-(bar-.+|notification|dock|panel|attached-panel|osd|window-switcher)$";
	# Super+1..9,0 -> workspace 1..10
	workspaceBinds = lib.concatMap (
		i:
		let
			ws = toString (i + 1);
			key = toString (lib.mod (i + 1) 10);
		in
		[
			"$mod, ${key}, workspace, ${ws}"
			"$mod SHIFT, ${key}, movetoworkspace, ${ws}"
		]
	) (lib.range 0 9);
in
{
	wayland.windowManager.hyprland = {
		enable = true;
		# stateVersion 24.11 already defaults to hyprlang (hyprland.conf); pinned
		# so a stateVersion bump doesn't silently switch to the lua format.
		configType = "hyprlang";

		settings = {
			"$mod" = "SUPER";

			monitor = [
				"eDP-1, preferred, auto, 1"
				"HDMI-A-1, preferred, auto, 1.5"
				", preferred, auto, 1"
			];

			# Only for this session (GNOME is untouched): run Electron apps
			# (VSCode, Cursor, Obsidian) natively instead of blurry XWayland on the 1.5x monitor.
			env = [ "NIXOS_OZONE_WL,1" ];

			exec-once = [ "noctalia" ];

			# Persistent so Noctalia's workspace widget shows empty workspaces too
			workspace = map (n: "${toString n}, persistent:true") (lib.range 1 5);

			# Enable touchpad gestures
			gesture = "3, horizontal, workspace";

			input = {
				kb_layout = "pt,us"; # same as GNOME's input sources; Super+Space switches
				kb_options = "numpad:mac"; # numpad always types digits, NumLock state ignored
				follow_mouse = 1; #window focus follows mouse
				touchpad = {
					natural_scroll = true;
					disable_while_typing = false; # same as GNOME
					clickfinger_behavior = true; # 2-finger click = right, 3 = middle
				};
				repeat_rate = 50; # rate = 1000/delay
				repeat_delay = 200;
			};
			general = {
				gaps_in = 5;
				gaps_out = 10;
				border_size = 2;
				layout = "dwindle";
			};

			decoration = {
				rounding = 10;
				blur = {
					enabled = true;
					size = 3;
					passes = 2;
				};
				shadow = {
					enabled = true;
					range = 4;
					render_power = 3;
				};
			};

			animations = {
				enabled = true;
			};

			dwindle = {
				preserve_split = true;
			};

			misc = {
				# Noctalia draws the wallpaper
				disable_hyprland_logo = true;
				force_default_wallpaper = 0;
			};

			# Noctalia animates its own surfaces; Hyprland's layer animations glitch on top
			layerrule = [
				"no_anim on, match:namespace ${noctaliaLayers}"
				"blur on, match:namespace ${noctaliaLayers}"
				"ignore_alpha 0.5, match:namespace ${noctaliaLayers}"
			];
			windowrule = [
				"float on, match:class ^(dev\\.noctalia\\.Noctalia)$"
			];

			bind = [
				"$mod SHIFT, RETURN, exec, kitty"
				"$mod, Q, killactive,"
				"$mod SHIFT, M, exit,"
				"$mod, V, togglefloating,"
				"$mod, F, fullscreen,"
				"$mod, P, pseudo,"
				"$mod, T, layoutmsg, togglesplit"

				# Noctalia
				"$mod, D, exec, ${ipc} panel-toggle launcher"
				"$mod, S, exec, ${ipc} panel-toggle control-center"
				"$mod, comma, exec, ${ipc} settings-toggle"
				"$mod SHIFT, V, exec, ${ipc} panel-toggle clipboard"
				"$mod, Escape, exec, ${ipc} panel-toggle session"
				"$mod SHIFT, W, exec, ${ipc} panel-toggle wallpaper"
				"$mod ALT, up, exec, ${ipc} wallpaper-random"
				"$mod CTRL, L, exec, ${ipc} session lock"
				"ALT, Tab, exec, ${ipc} window-switcher hold"
				"ALT SHIFT, Tab, exec, ${ipc} window-switcher hold reverse"

				# Keyboard layout pt <-> us (like GNOME)
				"$mod, SPACE, exec, hyprctl switchxkblayout all next"

				# Screenshots: saved to ~/Pictures and copied to the clipboard
				"$mod SHIFT, S, exec, ${ipc} screenshot-region"
				", Print, exec, ${ipc} screenshot-region"
				"SHIFT, Print, exec, ${ipc} screenshot-fullscreen"
				"ALT, Print, exec, ${ipc} screenshot-window"

				# Move focus / windows with mod + hjkl or arrows
				"$mod, H, movefocus, l"
				"$mod, L, movefocus, r"
				"$mod, K, movefocus, u"
				"$mod, J, movefocus, d"
				"$mod, left, movefocus, l"
				"$mod, right, movefocus, r"
				"$mod, up, movefocus, u"
				"$mod, down, movefocus, d"
				"$mod SHIFT, H, movewindow, l"
				"$mod SHIFT, L, movewindow, r"
				"$mod SHIFT, K, movewindow, u"
				"$mod SHIFT, J, movewindow, d"

				# Scroll through workspaces
				"$mod, mouse_down, workspace, e+1"
				"$mod, mouse_up, workspace, e-1"
			]
			++ workspaceBinds;

			# Tap Super alone -> launcher, like GNOME's overview search
			bindr = [ "$mod, SUPER_L, exec, ${ipc} panel-toggle launcher" ];

			# Repeat while held, and work on the lock screen
			bindel = [
				", XF86AudioRaiseVolume, exec, ${ipc} volume-up"
				", XF86AudioLowerVolume, exec, ${ipc} volume-down"
				", XF86MonBrightnessUp, exec, ${ipc} brightness-up"
				", XF86MonBrightnessDown, exec, ${ipc} brightness-down"
			];
			bindl = [
				", XF86AudioMute, exec, ${ipc} volume-mute"
				", XF86AudioPlay, exec, playerctl play-pause"
				", XF86AudioNext, exec, playerctl next"
				", XF86AudioPrev, exec, playerctl previous"
				"ALT, SPACE, exec, playerctl play-pause"
			];

			bindm = [
				# Move/resize windows with mod + LMB/RMB and dragging
				"$mod, mouse:272, movewindow"
				"$mod, mouse:273, resizewindow"
			];
		};
	};
}
