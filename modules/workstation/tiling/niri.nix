# niri session (scrollable tiling). Home Manager has no niri module, so the
# config is written as plain KDL. Keybinds mirror hyprland.nix where possible.
# Defaults/reference: https://github.com/YaLTeR/niri/wiki/Configuration:-Introduction
# Noctalia bits: https://docs.noctalia.dev/noctalia/compositor-settings/niri/
{ lib, ... }:
let
	ipc = "noctalia msg";
	workspaceBinds = lib.concatMapStrings (
		i:
		let
			ws = toString (i + 1);
			key = toString (lib.mod (i + 1) 10);
		in
		''
			Mod+${key} { focus-workspace ${ws}; }
			Mod+Shift+${key} { move-column-to-workspace ${ws}; }
		''
	) (lib.range 0 9);
in
{
	xdg.configFile."niri/config.kdl".text = ''
		input {
		    keyboard {
		        xkb {
		            layout "pt,us"
		            options "numpad:mac" // numpad always types digits, NumLock state ignored
		        }
		        repeat-delay 200
		        repeat-rate 50
		    }
		    touchpad {
		        tap
		        natural-scroll
		        click-method "clickfinger"
		    }
		    focus-follows-mouse max-scroll-amount="0%"
		}

		output "eDP-1" {
		    scale 1
		}
		output "HDMI-A-1" {
		    scale 1.5
		}

		environment {
		    NIXOS_OZONE_WL "1"
		}

		layout {
		    gaps 10
		    center-focused-column "never"
		    preset-column-widths {
		        proportion 0.33333
		        proportion 0.5
		        proportion 0.66667
		    }
		    default-column-width { proportion 0.5; }
		    focus-ring {
		        width 2
		    }
		}

		spawn-at-startup "noctalia"

		prefer-no-csd
		screenshot-path "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png"

		window-rule {
		    geometry-corner-radius 10
		    clip-to-geometry true
		}
		window-rule {
		    match app-id="dev.noctalia.Noctalia"
		    open-floating true
		}

		// Noctalia's blurred wallpaper copy behind the overview
		layer-rule {
		    match namespace="^noctalia-backdrop"
		    place-within-backdrop true
		}

		debug {
		    // Lets Noctalia notifications/launcher activate windows
		    honor-xdg-activation-with-invalid-serial
		}

		binds {
		    Mod+Shift+Slash { show-hotkey-overlay; }

		    Mod+Shift+Return { spawn "kitty"; }
		    Mod+Q { close-window; }
		    Mod+Shift+M { quit; }
		    Mod+O repeat=false { toggle-overview; }

		    // Noctalia
		    Mod+D { spawn-sh "${ipc} panel-toggle launcher"; }
		    Mod+S { spawn-sh "${ipc} panel-toggle control-center"; }
		    Mod+Comma { spawn-sh "${ipc} settings-toggle"; }
		    Mod+Shift+V { spawn-sh "${ipc} panel-toggle clipboard"; }
		    Mod+Escape { spawn-sh "${ipc} panel-toggle session"; }
		    Mod+Shift+W { spawn-sh "${ipc} panel-toggle wallpaper"; }
		    Mod+Alt+Up { spawn-sh "${ipc} wallpaper-random"; }
		    Mod+Ctrl+L allow-when-locked=true { spawn-sh "${ipc} session lock"; }
		    Alt+Tab { spawn-sh "${ipc} window-switcher hold"; }
		    Alt+Shift+Tab { spawn-sh "${ipc} window-switcher hold reverse"; }

		    // Keyboard layout pt <-> us (like GNOME)
		    Mod+Space { switch-layout "next"; }

		    // Screenshots via Noctalia, same as Hyprland
		    Mod+Shift+S { spawn-sh "${ipc} screenshot-region"; }
		    Print { spawn-sh "${ipc} screenshot-region"; }
		    Shift+Print { spawn-sh "${ipc} screenshot-fullscreen"; }
		    Alt+Print { spawn-sh "${ipc} screenshot-window"; }

		    XF86AudioRaiseVolume allow-when-locked=true { spawn-sh "${ipc} volume-up"; }
		    XF86AudioLowerVolume allow-when-locked=true { spawn-sh "${ipc} volume-down"; }
		    XF86AudioMute allow-when-locked=true { spawn-sh "${ipc} volume-mute"; }
		    XF86MonBrightnessUp allow-when-locked=true { spawn-sh "${ipc} brightness-up"; }
		    XF86MonBrightnessDown allow-when-locked=true { spawn-sh "${ipc} brightness-down"; }
		    XF86AudioPlay allow-when-locked=true { spawn "playerctl" "play-pause"; }
		    XF86AudioNext allow-when-locked=true { spawn "playerctl" "next"; }
		    XF86AudioPrev allow-when-locked=true { spawn "playerctl" "previous"; }
		    Alt+Space allow-when-locked=true { spawn "playerctl" "play-pause"; }

		    // Focus: h/l move between columns, j/k inside a column
		    Mod+H { focus-column-left; }
		    Mod+L { focus-column-right; }
		    Mod+J { focus-window-or-workspace-down; }
		    Mod+K { focus-window-or-workspace-up; }
		    Mod+Left { focus-column-left; }
		    Mod+Right { focus-column-right; }
		    Mod+Down { focus-window-or-workspace-down; }
		    Mod+Up { focus-window-or-workspace-up; }
		    Mod+Home { focus-column-first; }
		    Mod+End { focus-column-last; }

		    Mod+Shift+H { move-column-left; }
		    Mod+Shift+L { move-column-right; }
		    Mod+Shift+J { move-window-down-or-to-workspace-down; }
		    Mod+Shift+K { move-window-up-or-to-workspace-up; }

		    // Stack windows into / out of a column
		    Mod+BracketLeft { consume-or-expel-window-left; }
		    Mod+BracketRight { consume-or-expel-window-right; }

		    // Sizing
		    Mod+R { switch-preset-column-width; }
		    Mod+F { maximize-column; }
		    Mod+Shift+F { fullscreen-window; }
		    Mod+C { center-column; }
		    Mod+Minus { set-column-width "-10%"; }
		    Mod+Equal { set-column-width "+10%"; }
		    Mod+V { toggle-window-floating; }
		    Mod+W { toggle-column-tabbed-display; }

		    // Monitors
		    Mod+Ctrl+Left { focus-monitor-left; }
		    Mod+Ctrl+Right { focus-monitor-right; }
		    Mod+Shift+Ctrl+Left { move-column-to-monitor-left; }
		    Mod+Shift+Ctrl+Right { move-column-to-monitor-right; }

		    // Workspaces
		    Mod+WheelScrollDown cooldown-ms=150 { focus-workspace-down; }
		    Mod+WheelScrollUp cooldown-ms=150 { focus-workspace-up; }
		    Mod+WheelScrollRight { focus-column-right; }
		    Mod+WheelScrollLeft { focus-column-left; }
		${workspaceBinds}
		}
	'';
}
