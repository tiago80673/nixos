# xremap is insecure if run by user as it requires user processes to be able to listen to keypresses, allowing keyloggers.
# xremap-flake allows to run as a system service (secure), but doesn't work with gnome integration to detect active window specific key remaps. see https://github.com/xremap/nix-flake/blob/master/docs/HOWTO.md#nixos
# upstream xremap works with gnome extension as system service but its just not ported yet to nixos. see https://github.com/xremap/xremap/blob/master/doc/README.md#running-xremap

{config, inputs, pkgs, lib, ...}:
let
	# xremap is built with a single window-detection backend, and one built for
	# the wrong desktop can't see the focused app (application.only never matches).
	# So run one instance per session, each gated on XDG_CURRENT_DESKTOP, which
	# every session imports into the systemd user manager before its target.
	xremapPkgs = inputs.xremap-flake.packages.${pkgs.stdenv.hostPlatform.system};
	base = config.systemd.user.services.xremap;
	mkSessionService = desktop: package: {
		inherit (base) description path after wantedBy;
		unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=${desktop}";
		serviceConfig = base.serviceConfig // {
			ExecStart = lib.replaceStrings
				[ "${config.services.xremap.package}" ] [ "${package}" ]
				base.serviceConfig.ExecStart;
		};
	};
in
{
	services.xremap = {
		enable = true;
		withGnome = true;
		serviceMode = "user";
		userName = "tiagoc";
		watch = true;
		config.keymap = [{
			name = "Allow sideberry to catch Ctrl Tab";
			application.only = "firefox";
			remap = {
				"C-Tab" = "C-Shift-3";
				"C-Shift-Tab" = "C-Shift-4";
			};
		}];
	};
	# requires gnome extension that is enabled in hm

	systemd.user.services = {
		xremap.unitConfig.ConditionEnvironment = "XDG_CURRENT_DESKTOP=GNOME";
		xremap-niri = mkSessionService "niri" xremapPkgs.xremap-niri;
		xremap-hypr = mkSessionService "Hyprland" xremapPkgs.xremap-hypr;
	};
}
