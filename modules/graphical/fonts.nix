{pkgs, ...}:
{
    fonts.packages = with pkgs; [
	nerd-fonts.noto

	# fonts used by Claude-generated decks (pptx)
	corefonts # Arial, Georgia, Courier New, Times New Roman
	ibm-plex
	jetbrains-mono
	source-serif # Source Serif 4

    ];

    #fonts.fontconfig.enable = true; # try and make nvim detect correct font
    #console.packages = [pkgs.nerdfonts];
}
