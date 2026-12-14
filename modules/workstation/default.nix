{inputs, ...}: {
    imports = [
    ./home.nix
    #./nixvim  this is imported inside home.nix, just because I want to have my NixVim managed through home-manager
	./flatpak.nix
	inputs.xremap-flake.nixosModules.default
	./xremap.nix
	./mouse-lights.nix
	./remote-access.nix
	./gaming.nix
	./tiling # hyprland + niri sessions with noctalia, alongside gnome
    ];
}
