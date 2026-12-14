{...}:
{
	# native steam (not flatpak): sets up the FHS env + 32-bit graphics (hardware.graphics.enable32Bit) proton needs.
	# windows-only games run through proton: game Properties > Compatibility > force a Proton version
	programs.steam = {
		enable = true;
		remotePlay.openFirewall = true;
	};
}
