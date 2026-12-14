{ config, ... }:{
	# Ctrl-R fuzzy history search (also Ctrl-T for files, Alt-C for cd)
	programs.fzf = {
		enable = true;
		enableZshIntegration = true;
	};

	programs.zsh = {
		enable = true;
		# Keep .zshrc/.zshenv in ~ (legacy default for stateVersion < 26.05).
		dotDir = config.home.homeDirectory;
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

		# WhatsApp in Waydroid: `wpp` launches it, `wpp update` installs the latest official APK,
		# `wpp grab` copies photos/videos (incl. view-once) saved since the last grab to ~/Downloads/WhatsApp
		# (`wpp grab all` ignores the last-grab marker)
		siteFunctions.wpp = ''
  if [ "$1" = "grab" ]; then
	local wd="$HOME/.local/share/waydroid/data" out="$HOME/Downloads/WhatsApp"
	local app="$wd/data/com.whatsapp/files" media="$wd/media/0/Android/media/com.whatsapp/WhatsApp/Media"
	local stamp="$out/.last-grab" start="$out/.grab-start" f mime ext name n=0 since=()
	mkdir -p "$out"
	[ "$2" != all ] && [ -e "$stamp" ] && since=(-newer "$stamp")
	sudo -v || return 1
	touch "$start"
	sudo find "$media" "$app" -type f "''${since[@]}" -not -name '.*' -not -path "$media/.*" \
	  -not \( -path "$app/*" -size -20k \) \
	  -not -path '*/Sent/*' -not -path '*/Logs/*' \
	  -not -ipath '*sticker*' -not -ipath '*avatar*' -not -ipath '*profile*' -print0 2>/dev/null |
	while IFS= read -r -d "" f; do
	  mime=$(sudo file -b --mime-type "$f")
	  case "$mime" in image/*|video/*) ;; *) continue ;; esac
	  ext="''${mime#*/}"; [ "$ext" = jpeg ] && ext=jpg; [ "$ext" = quicktime ] && ext=mov
	  name="''${f:t}"; [[ "$name" == *.* ]] || name="$name.$ext"
	  [[ "$f" == "$app"/* ]] && name="viewonce-$name"
	  [ -e "$out/$name" ] && continue
	  sudo cat "$f" > "$out/$name" && echo "  $name" && n=$((n+1))
	done
	mv "$start" "$stamp"
	echo "Copied $n new file(s) to $out"
	[ "$n" -eq 0 ] && echo "Nothing new - make sure the media finished downloading in WhatsApp, or try: wpp grab all"
	[ "$n" -gt 0 ] && xdg-open "$out" >/dev/null 2>&1 &!
	return
  fi

  if ! waydroid status 2>/dev/null | grep -q 'Session:.*RUNNING'; then
	echo "Starting Waydroid session..."
	setsid -f waydroid session start >/dev/null 2>&1
	until waydroid status 2>/dev/null | grep -q 'Session:.*RUNNING'; do sleep 1; done
	sleep 5
  fi

  if [ "$1" = "update" ]; then
	local url apk="$HOME/Downloads/WhatsApp-latest.apk"
	url=$(curl -sL -A 'Mozilla/5.0' https://www.whatsapp.com/android/ \
	  | grep -oE 'https://scontent[^"]*\.apk[^"]*' | head -1 | sed 's/&amp;/\&/g')
	[ -z "$url" ] && { echo "Error: couldn't find APK link on whatsapp.com"; return 1; }
	curl -L -A 'Mozilla/5.0' -o "$apk" "$url" || return 1
	waydroid app install "$apk" && echo "WhatsApp updated."
	return
  fi

  waydroid app launch com.whatsapp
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
