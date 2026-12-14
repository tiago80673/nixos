# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  #config,
  inputs,
  pkgs,
  lib,
  ...
}:

let
  # --- Cartão de Cidadão: browser client-cert auth support ---
  # The PKCS#11 module (loaded by Firefox via programs.firefox policies below)
  # shows its PIN prompt by spawning a separate Qt helper hardcoded at the
  # path /app/bin/pteiddialogsQTsrv. That path only exists inside the GUI
  # app's sandbox, so from a browser the signing step blocks and TLS times
  # out. Fix: materialise /app, and wrap the helper with the Qt plugin env it
  # needs (the browser process doesn't provide it).
  ccMiddleware = pkgs.autenticacao-gov-pt-bin;
  ccQtPlugins = lib.makeSearchPathOutput "bin" pkgs.qt5.qtbase.qtPluginPrefix [
    pkgs.qt5.qtbase
    pkgs.qt5.qtwayland
    pkgs.qt5.qtsvg
  ];
  ccAppDir = pkgs.runCommand "pteid-app-dir" {
    nativeBuildInputs = [ pkgs.makeBinaryWrapper ];
  } ''
    # Mirror the middleware's app/ tree: lib and share as whole-dir symlinks;
    # bin as a fresh dir of per-file symlinks (it also holds the .qm
    # translations the helper loads) with the helper replaced by a wrapper
    # that provides the Qt platform plugins the browser process lacks.
    mkdir -p $out/bin
    ln -s ${ccMiddleware}/app/lib $out/lib
    ln -s ${ccMiddleware}/app/share $out/share
    for f in ${ccMiddleware}/app/bin/*; do
      ln -s "$f" "$out/bin/$(basename "$f")"
    done
    rm $out/bin/pteiddialogsQTsrv
    # Force XCB (XWayland): this legacy Qt5 dialog renders wrong under Wayland
    # and its exec() returns Rejected on the OK click, which the module reads
    # as EIDMW_ERR_PIN_CANCEL (endless PIN re-prompt). XCB fixes both.
    makeWrapper ${ccMiddleware}/app/bin/pteiddialogsQTsrv $out/bin/pteiddialogsQTsrv \
      --prefix QT_PLUGIN_PATH : "${ccQtPlugins}" \
      --set QT_QPA_PLATFORM xcb
  '';
in

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./pkgs/change-keyboard-layout-on-usb-event/change-keyb-layout.nix
    ./modules/workstation/default.nix
    ./modules/graphical
	# ./specialisations.nix
  ];
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver # iHD VA-API driver for Intel Broadwell+ (Iris Xe / Alder Lake). Fixes "vaInitialize failed" -> Stremio black screen & frozen video.
    ];
  };
  # Force libva to select the Intel iHD driver.
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 20; # cap boot menu entries / kept generations
  boot.loader.efi.canTouchEfiVariables = true;

  # Automatically garbage-collect old generations so the store doesn't fill the disk.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  networking.nameservers = ["1.1.1.1" "1.0.0.1"];
  networking.resolvconf.dnsSingleRequest = true;
  networking.hostId = "72fc596a";
  # Root is on ZFS. 26.11 flips this default to false; keep forcing the import
  # so a pool last imported elsewhere (e.g. a rescue USB) still boots.
  boot.zfs.forceImportRoot = true;
  networking.hostName = "piupiu"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true; # Enables wireless support via wpa_supplicant.
	networking.networkmanager = {
		enable = true; # Easiest to use and most distros use this by default.
		# dont override our nameservers
		dns = "none";
		plugins = with pkgs; [
			networkmanager-openvpn
		];
	};

  nix = {
    registry = {
      self.flake = inputs.self;
      nixpkgs = {
        from = {
          id = "nixpkgs";
          type = "indirect";
        };
        flake = inputs.nixpkgs;
      };
    };
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
	#helps to speed up evaluation
	eval-cache = true;
    };
    channel.enable = false;
    nixPath = [
      "nixpkgs=${inputs.nixpkgs.outPath}"
    ];
  };

  # Set your time zone.
  #time.timeZone = "Europe/Lisbon"; managed by gnome dconf. this is very strict and doesn't allow override

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    #   font = "Lat2-Terminus16";
    keyMap = "pt-latin9";
    #   useXkbConfig = true; # use xkb.options in tty.
  };

	

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Configure keymap in X11
  services.xserver.xkb.layout = "pt";
  services.xserver.xkb.options = "numpad:mac"; # numpad always types digits, NumLock state ignored
  # services.xserver.xkb.options = "eurosign:e,caps:escape";
  #services.xserver.exportConfiguration = true;

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Smartcard / ID-card reader (Advance CR ID237 = Alcor Micro AU9540, CCID).
  # PC/SC daemon; the CCID driver is included by default.
  services.pcscd.enable = true;

  # Enable sound.
  # hardware.pulseaudio.enable = true;
  # OR
  hardware.bluetooth = {
		enable = true;
		settings = {
			General = {
				ControllerMode = "bredr";
				Experimental = true;
			};
			Policy = {
				AutoEnable = true;
			};
		};
	};
  services.pipewire = {
    enable = true;
    pulse.enable = true; #emulate pulse in pipewire for backwards compatibility
	alsa.enable = true;
	alsa.support32Bit = true;
	wireplumber.enable = true;
		extraConfig.pipewire."90-bluetooth-policy" = {
			"context.properties" = {
				"bluez5.roles" = [ "a2dp_sink" "a2dp_source" ];
			};
		};

	};

  # Enable touchpad support (enabled default in most desktopManager).
  services.libinput.enable = true;

	#netbird
	services.netbird.enable = true;
	services.netbird.package = pkgs.unstable.netbird;
	services.netbird.clients.default.autoStart = false; # netbird autoconnects to the last available connection automatically

  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;
		
  
  virtualisation.docker = {
		enable = true;
		enableOnBoot = false;
		# rootless = { # openwhisk isnt working ootb with rootless. maybe we could run both dockers
		# 	enable = true;
		# 	setSocketVariable = true;
		# };
	};

  users.mutableUsers = false; # usefull anyways but I needed this to allow gnome login to have list of users instead of typing each time the user
  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.tiagoc = {
    name = "tiagoc";
    description = "Tiago Caixinha";
    isNormalUser = true;
    extraGroups = [
      "wheel"
	  #"docker" unsafe to be in docker group, just use sudo every time instead. There is a know privilege escalation by launching containers with special perms
      "input"
      "uinput" #required by xremap
      "video"
      "render"
      "networkmanager"
      "dialout"
	  "libvirtd" # allow interaction with libvirt daemon that talks to qemu/kvm
		"audio"
    ];
    hashedPassword = "$y$j9T$wSVFQ9KXOcedSQ.rdH4E0/$QCmD7jMQN27WU5vFOKVnuaE1WmnFZrLFNhmz4noDZR0";

  };

  programs.firefox={
	enable = true;
	nativeMessagingHosts.packages = [ pkgs.tridactyl-native ];
	# Cartão de Cidadão PKCS#11 module, so Firefox can present the card's
	# client certificate (e.g. mj.pt / gov sites). MUST live here (the NixOS
	# module writes /etc/firefox/policies/policies.json, which takes precedence
	# over the home-manager-wrapped package's distribution/policies.json).
	policies.SecurityDevices.Add = {
		"Autenticação.gov (Cartão de Cidadão)" =
			"${ccMiddleware}/app/lib/libpteidpkcs11.so";
	};
  };

  # Materialise /app so the PKCS#11 module finds its (Qt-wrapped) PIN-dialog
  # helper at the path it hardcodes. See the ccAppDir note above.
  systemd.tmpfiles.rules = [
    "L+ /app - - - - ${ccAppDir}"
  ];

   services.udev.extraRules = ''
KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{serial}=="*vial:f64c2b3c*", MODE="0660", GROUP="users", TAG+="uaccess", TAG+="udev-acl"
SUBSYSTEM=="block", ENV{ID_PATH}=="*-usb-*", ENV{UDISKS_SYSTEM}="0"
''; # allow vial detection; and treat USB-attached disks as removable.
    # The Verbatim enclosure speaks UAS with ATA passthrough, so udev reports
    # ID_BUS=ata and removable=0. udisks2 then classes it as an internal
    # system disk and every mount needs polkit admin auth
    # (filesystem-mount-system). UDISKS_SYSTEM=0 puts it back on the normal
    # removable-media path, so it mounts from the file manager without a
    # password prompt.




  #enhanced man pages
  # change to use the lazy evaluation of man pages
  # documentation.dev.enable = true;
  # documentation.man.enable = true;
  # documentation.info.enable = true;
  # documentation.doc.enable = true;

	users.defaultUserShell = pkgs.zsh;
	programs.zsh.enable = true;
	
	programs.nh = {
		enable = true;
		flake = "/home/tiagoc/nixos"; #ew hardcoded path, make this better
	};

  environment.shellAliases = {
		rb = "sudo -v; nixos-rebuild switch --sudo";
		rbn = "sudo -v; nh os switch";
		rbcd = "cd $(dirname $(realpath /etc/nixos/flake.nix))";
	};
	
  security.sudo.extraConfig = ''
    Defaults        timestamp_timeout=-1
  '';


  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    vim

	#smartcard / id-card reader
	pcsc-tools   # `pcsc_scan` to test reader + card detection
	opensc       # generic PKCS#11 driver + `opensc-tool`

	#core
	linux-manual
	man-pages
	man-pages-posix
	htop

	ripgrep
	google-chrome
	usbutils
	cryptsetup # LUKS tooling; also lets udisks2 prompt-and-mount the
	           # encrypted Verbatim USB drive from the file manager
	libva-utils # `vainfo` — verify VA-API hardware video decode works
	unzip
	python313
	gnome-extension-manager
	wireguard-tools
	shotcut
	obs-studio
	unstable.code-cursor
	# pinned to unstable for a newer version (>=1.1.3); the 26.05-snapshot beta.13 was broken by an upstream web-UI update (mpv LOADING_FAILED, no video)
	# 1.3.0 moved to GTK4, whose ibus IM module recurses forever (GtkTextView ->
	# ibus_im_context_set_client_widget -> GtkTextView ...) and stack-overflows on
	# launch. GNOME sets GTK_IM_MODULE=ibus globally, so force the built-in one here.
	(symlinkJoin {
		name = "stremio-linux-shell";
		paths = [ unstable.stremio-linux-shell ];
		nativeBuildInputs = [ makeWrapper ];
		postBuild = ''
			wrapProgram $out/bin/stremio --set GTK_IM_MODULE simple
		'';
	})
	dconf2nix
	dconf-watch-dump
	ncspot
	devenv
	tree
	ffmpeg
	obsidian
	gitFull
    waypipe
    vial
    fd
    wl-clipboard
    wl-clipboard-x11
    vscode-fhs
    llvmPackages_19.clang-tools
    mpi
    gnumake
    llvmPackages_19.openmp
    gcc
    resources
    docker
    docker-compose
	libreoffice-qt6
	foliate	
	unstable.antigravity-ide-fhs
	kitty
	numactl
	file	
	anydesk
	scrcpy # mirror/control an Android device over USB (drives the phone from here)
	android-tools # `adb`, which scrcpy talks to. The old `programs.adb.enable`
	              # was removed in 26.05: systemd 258 emits the uaccess udev
	              # rules itself, so no `adbusers` group is needed any more.
	drawing
  ];

	virtualisation.waydroid.enable = true;
	virtualisation.waydroid.package = pkgs.waydroid-nftables; #new kernels use nftables instead

	services.grafana = {
		enable = false;
		settings = {
			server = {
				http_addr = "127.0.0.1";
				http_port = 3000;
				enable_gzip = true;
			};
		};
	};

	# when both available, tell getaddrinfo() to prefer ipv4 over ipv6
	environment.etc = {
	  "gai.conf" = {
		text = ''
		  precedence ::ffff:0:0/96  100
		'';
		mode = "0644"; # Standard config file permissions
	  };
	};
  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "24.11"; # Did you read the comment?
  
  programs.nix-ld.enable = true;

}
