{
	pkgs,
	lib,
	...
}:
let
	mkEngine =
		{ name, alias, url, iconHost ? builtins.head (builtins.match "https?://([^/]+).*" url) }:
		{
			inherit name;
			urls = [ { template = url; } ];
			iconMapObj."16" = "https://icons.duckduckgo.com/ip3/${iconHost}.ico";
			definedAliases = [ alias ];
		};
in
{
	programs.firefox = {
		# Keep profiles in ~/.mozilla/firefox (legacy default for stateVersion < 26.05).
		configPath = ".mozilla/firefox";
		enable = true; # note that this will create a new firefox profile on ~/.mozilla/firefox with the name bellow. Can check profiles on about:profiles
		# NOTE: the Cartão de Cidadão PKCS#11 SecurityDevices policy lives in the
		# SYSTEM firefox config (configuration.nix), because /etc/firefox/policies
		# takes precedence over this HM-wrapped package's distribution policies.
		profiles."tiagocaixinha" = { # if tiagocaixinha folder already exists it will try to apply this on top of what's there afaik
			settings = {
				"browser.download.open_pdf_attachments_inline" = true; # avoid downloading
				"toolkit.legacyUserProfileCustomizations.stylesheets" = true; # allow custom css
				#remove swipe gestures
			    "browser.gesture.swipe.left" = "cmd_scrollLeft";
			    "browser.gesture.swipe.right" = "cmd_scrollRight";
				#condense ui
				"browser.uidensity" = 1;
				# Bookmarks are built in to sideberry
				"browser.toolbars.bookmarks.visibility" = "never";
			};
			# Icons come from DuckDuckGo's favicon service, keyed on the URL's host.
			# Set iconHost when DDG has no icon for that host (it 404s with a placeholder).
			search.engines = lib.mapAttrs (_: mkEngine) {
				wikipedia-pt    = { name = "Wikipedia (pt)";  alias = "@wp";  url = "https://pt.wikipedia.org/w/index.php?search={searchTerms}"; };
				youtube         = { name = "Youtube";         alias = "@y";   url = "https://www.youtube.com/results?search_query={searchTerms}"; };
				web-archive     = { name = "Wayback Machine"; alias = "@wa";  url = "http://web.archive.org/web/{searchTerms}"; };
				ask-gpt         = { name = "GPT";             alias = "@gpt"; url = "https://chatgpt.com/?q={searchTerms}"; };

				# NixOS
				nixos-wiki      = { name = "NixOS Wiki";      alias = "@nw";  url = "https://wiki.nixos.org/w/index.php?search={searchTerms}"; };
				nix-packages    = { name = "Nixpkgs";         alias = "@np";  url = "https://search.nixos.org/packages?query={searchTerms}"; iconHost = "nixos.org"; };
				nixos-options   = { name = "NixOS";           alias = "@no";  url = "https://search.nixos.org/options?query={searchTerms}";  iconHost = "nixos.org"; };
				nix-flakes      = { name = "Nix Flakes";      alias = "@nf";  url = "https://search.nixos.org/flakes?query={searchTerms}";   iconHost = "nixos.org"; };
				my-nixos        = { name = "My NixOS";        alias = "@na";  url = "https://mynixos.com/search?q={searchTerms}"; };
				github-nix      = { name = "Github Nix";      alias = "@ng";  url = "https://github.com/search?q=language%3ANix+{searchTerms}&type=code"; iconHost = "nixos.org"; };
				homemanager-nix = { name = "Home-Manager";    alias = "@nh";  url = "https://home-manager-options.extranix.com/?query={searchTerms}"; };
				nvim-nix        = { name = "NixVim";          alias = "@nv";  url = "https://nix-community.github.io/nixvim/plugins/copilot-lsp/index.html?search={searchTerms}"; iconHost = "nixos.org"; };
			};
			userChrome = ''
				/* Only show close button on the active tab */
				.tabbrowser-tab:not([selected]) .tab-close-button {
					visibility: collapse !important;
				}

				/* Hide tabs bar, sideberry setup*/
				#TabsToolbar {
					visibility: collapse;
				}
				/* Remove extra space above content I think this is not doing shit */
				#navigator-toolbox {
				  border-bottom: none !important;
				}
			'';
			  extensions.packages = with pkgs.nur.repos.rycee.firefox-addons; [
				# essencial extensions
				tridactyl
				bitwarden
				# other extensions are added as I log in mozzila account, and even has the advantage of turning them on automatically
			  ];
		};
	};
}
