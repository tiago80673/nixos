{...}:{
	programs.zsh = {
		enable = true;
		autocd = true;
		defaultKeymap = "emacs";

		enableCompletion = true;
		enableVteIntegration = true;
		autosuggestion.enable = true;
		syntaxHighlighting.enable = true;

		history = {
			expireDuplicatesFirst = true;
			extended = true;
			ignoreDups = true;
		};
		oh-my-zsh = {
			enable = true;
			theme = "";
		};

		shellAliases = {
			zathura = "zathura --fork";
		};
		
		siteFunctions.unnix = ''
  local file="$1"

  if [ -z "$file" ]; then
	echo "Usage: unnix <file>"
	return 1
  fi

  if [ ! -f "$file" ]; then
	echo "Error: file does not exist"
	return 1
  fi

  local tmp="''${file}.tmp.$$"

  cp "$file" "$tmp" &&
  chmod u+w "$tmp" &&
  mv "$tmp" "$file" &&

  echo "Now editable: $file"
		'';

		# Opt out of the skills CLI's telemetry for `npx skills` only. Not a global
		# session var: Claude Code also reads DISABLE_TELEMETRY and it disables
		# feature flags, which hides /remote-control.
		siteFunctions.npx = ''
  if [[ "$1" == skills* ]]; then
	DISABLE_TELEMETRY=1 command npx "$@"
  else
	command npx "$@"
  fi
		'';

		# Ask Claude a single question right from the command line
		siteFunctions.ask = ''
  claude -p "$*"
		'';




		initContent = ''
		  autoload -U colors && colors

		  # Show GitHub icon when in a git repo (requires Nerd Font)
		  function git_icon() {
			if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
			  echo "%B%F{magenta} %f%b"
			fi
		  }

		  # Bright bold green user@host, darker bold green path
		  PROMPT='%B%F{green}[%n@%m:%f%b%B%F{28}%~%f%b%B%F{green}]%f%b$(git_icon)%B%F{green}$%f%b '

		  # Optional: show current branch name on the right in bold cyan
		  RPROMPT='%B%F{cyan}$(git rev-parse --abbrev-ref HEAD 2>/dev/null)%f%b'

		  [[ -n $CMD ]] && eval "$CMD"
		'';
	};
}
