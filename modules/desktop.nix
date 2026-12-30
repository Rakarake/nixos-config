# Main "system config", common desktop settings go here
{ inputs, self, ... }: {
  flake.homeModules.desktop = { pkgs, lib, ... }: let
    pkgs-unstable = import inputs.nixpkgs-unstable { system = pkgs.stdenv.hostPlatform.system; config.allowUnfree = true; };
  in {
    imports = [
      self.homeModules.bash
      self.homeModules.devenv
    ];

    # Terminal
    programs.foot = {
      enable = true;
      server.enable = true;
      settings = {
        main = {
          term = "xterm-256color";
          #font = "GoMono Nerd Font:size=11";
          resize-by-cells = "false";
        };
        #colors-dark.alpha = lib.mkForce 0.82;
        #colors-light.alpha = lib.mkForce 0.82;
      };
    };
    stylix.targets.foot.enable = true;
    xdg.terminal-exec = {
      enable = true;
      settings = {
        default = [
          "footclient.desktop"
        ];
      };
    };

    # Mpv
    programs.mpv = {
      enable = true;
      config = {
        hr-seek = "yes";
        osd-on-seek = "no";
      };
      scripts = with pkgs.mpvScripts; [
        mpris
        thumbfast
        modernx
        webtorrent-mpv-hook
      ];
      bindings = {
        DEL = "script-message osc-visibility cycle";
        h = "script-message osc-visibility never";
      };
    };

    # Browser
    programs.librewolf = {
      enable = true;
      settings = {
        # Vertical tabs
        "sidebar.verticalTabs" = true;
        # Don't restore previous session on startup
        "browser.startup.page" = 1;
        # Enable webgl
        #"webgl.disabled" = false;
        # Don't clear cookies and history
        "privacy.clearOnShutdown.history" = false;
        "privacy.clearOnShutdown.cookies" = false;
        "privacy.sanitize.sanitizeOnShutdown" = false;
        # Force big scrollbars
        "widget.non-native-theme.scrollbar.size.override" = 25;
        # Middle mouse button scrolling
        "general.autoScroll" = true;

        # Change fingerprint protection.
        #"privacy.fingerprintingProtection" = false;
        "privacy.resistFingerprinting" = true;
        #"privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme";
      };
      profiles = {
        default = {
          name = "default";
          isDefault = true;
          extensions.force = true;
        };
      };
    };

    # Mpd
    services.mpd = {
      enable = true;
      musicDirectory = "~/Music";
      extraConfig = ''
        playlist_directory "~/Music/mpd-playlists"
        audio_output {
          type "pipewire"
          name "MPD Pipewire Output"
        }
      '';
    };
    #services.mpdris2-rs.enable = true;

    xdg.userDirs.setSessionVariables = true;

    # Ghci prompt
    home.file.".ghci".source = ./rakarake/.ghci;

    # SSH
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
      #matchBlocks."ssh.rakarake.xyz".proxyCommand = "${pkgs.cloudflared}/bin/cloudflared access ssh --hostname ssh.rakarake.xyz";
    };

    # Pdf viewer
    programs.zathura = {
      enable = true;
      options = {
        selection-clipboard = "clipboard";
      };
    };

    # Virt-manager error free
    #dconf.settings = {
    #  "org/virt-manager/virt-manager/connections" = {
    #    autoconnect = [ "qemu:///system" ];
    #    uris = [ "qemu:///system" ];
    #  };
    #};

    # Mangohud
    programs.mangohud = {
      enable = true;
      settings = {
        toggle_hud = "Shift_L+F12";
        toggle_preset = "Shift_L+F10";
        toggle_hud_position = "Shift_L+F11";
        toggle_fps_limit = "Shift_L+F1";
        toggle_logging = "Shift_L+F2";
        reload_cfg = "Shift_L+F4";
        upload_log = "Shift_L+F3";

        no_display = true;
      };
    };

    # User specific packages
    home.packages = with pkgs; [
      zathuraPkgs.zathura_pdf_mupdf
      nicotine-plus
      r2modman
      #pkgs.osu-lazer
      supertuxkart
      gamescope
      audacity
      pkgsRocm.blender
      emote
      gcolor3
      handbrake
      video-trimmer
      file-roller
      rclone
      #gnome-clocks
      gnupg1
      gimp3
      #obsidian
      hieroglyphic
      #strawberry
      renderdoc
      discord
      pkgs-unstable.yt-dlp
      pkgs-unstable.komikku
      libresprite
      blobdrop  # terminal drag-and-drop
      osu-lazer-bin  # official appimage version
      openrct2  # Open Roller Coaster Tycoon 2
      skim
      exiftool  # Used by yazi for checking exif info
      p7zip-rar
      inputs.glonkers.packages.${system}.default
      vkquake
      imagemagick

      (pkgs.writeShellScriptBin "choose-camera" ''
        scrcpy --no-window --video-source=camera --camera-size=1920x1080 --camera-facing=back --v4l2-sink=/dev/video1 --no-playback
      '')
      (pkgs.writeShellScriptBin "project-chooser" ''
        dir=$(ls ~/Projects/ | rofi -matching fuzzy -dmenu -p "Choose project: ") && footclient sh -c "cd ~/Projects/$dir && tmux attach -t $dir || tmux new -s $dir"
      '')
      (pkgs.writeShellScriptBin "appimage-chooser" ''
        app=$(ls ~/Programs/AppImages/ | rofi -matching fuzzy -dmenu); appimage-run ~/Programs/AppImages/$app
      '')
      (pkgs.writeShellScriptBin "open-notes" ''
        footclient sh -c "cd ~/Notes/ && tmux attach -t notes || tmux new -s notes $EDITOR"
      '')
      (pkgs.writeShellScriptBin "watch-video-locally" ''
        mkdir ~/Videos/Youtube || true
        cd ~/Videos/Youtube
        url=$(wl-paste)
        file=$(yt-dlp --no-warnings --print after_move:filepath $url)
        xdg-open "$file"
      '')
      (pkgs.writeShellScriptBin "append-collage" ''
        # Append to a temporary collage
        wl-paste -t image/png > /tmp/clip.png
        # top->bottom
        # left->right: use +append
        if ls /tmp/collage.png; then
          magick /tmp/collage.png /tmp/clip.png -append /tmp/collage.png
        else
          mv /tmp/clip.png /tmp/collage.png
        fi
        wl-copy -t image/png < /tmp/collage.png
      '')
      (pkgs.writeShellScriptBin "delete-collage" ''
        rm /tmp/collage.png
      '')

      # Emulators
      #fceux -- put this in project flake instead, use retroarch for emulation
      #torzu
      ryubing
      (pkgs.retroarch.withCores (
        cores: with cores; [
          mesen
          bsnes
          citra
          parallel-n64
          mgba
        ]
      ))

      # Minecraft time
      glfw3-minecraft
      jdk21

      texliveSmall

      # AppImage manager
      #inputs.app-manager.packages.x86_64-linux.default

      # Custom scripts
      self.packages.${pkgs.stdenv.hostPlatform.system}.collect-garbage
    ];

    #home.pointerCursor.enable = true;

    # MPD Client.
    programs.rmpc = {
      enable = true;
      config = ''
        (
          enable_mouse: true,
        )
      '';
    };

    xdg.mimeApps = {
      enable = true;
      defaultApplications = let 
        file-manager = "yazi.desktop";
        browser = "librewolf.desktop";
        mail-client = "thunderbird.desktop";
        audio-player = "mpv.desktop";
        video-player = "mpv.desktop";
        image-viewer = "imv.desktop";
        pdf-viewer = "org.pwmt.zathura.desktop";
      in {
        # Browser
        "application/x-extension-htm"   = browser;
        "application/x-extension-html"  = browser;
        "application/x-extension-shtml" = browser;
        "application/x-extension-xht"   = browser;
        "application/x-extension-xhtml" = browser;
        "application/xhtml+xml"         = browser;
        "text/html"                     = browser;
        "x-scheme-handler/about"        = browser;
        "x-scheme-handler/chrome"       = browser;
        "x-scheme-handler/ftp"          = browser;
        "x-scheme-handler/http"         = browser;
        "x-scheme-handler/https"        = browser;
        "x-scheme-handler/unknown"      = browser;

        # Mail
        "handler/mailto" = mail-client;

        # Multimedia
        "audio/flac"       = audio-player;
        "audio/mp3"        = audio-player;
        "video/mp4"        = video-player;
        "video/x-matroska" = video-player;
        "video/webm"       = video-player;
        "image/png"        = image-viewer;
        "image/jpeg"       = image-viewer;
        "image/webp"       = image-viewer;
        "image/gif"        = image-viewer;
        "application/pdf"  = pdf-viewer;

        # File manager
        "inode/directory" = file-manager;
      };
    };

    programs.vesktop.enable = true;

    #programs.element-desktop.enable = true;

    #age.secrets.rakarake-rclone-webdav = {
    #  file = ../../secrets/rakarake-rclone-webdav.age;
    #  mode = "600";
    #};

    # Moment
    #nixpkgs.config.permittedInsecurePackages = [
    #  "olm-3.2.16" # For nheko matrix client
    #  "fluffychat-linux-1.26.1" # Fluffychat
    #  "electron-27.3.11"
    #  "dotnet-runtime-7.0.20" # Vintage story
    #  "mbedtls-2.28.10" # I have no idea
		#	"pnpm-10.29.2" # Vestkop
    #];

    xdg.desktopEntries =
      let
        # A desktop entry that launches an electron app with ozone turned on
        electronWaylandApp = name: {
          name = "${name} wayland";
          exec = "${name} --ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-webrtc-pipewire-capturer";
          icon = name;
        };
        qtWaylandApp = name: {
          name = "${name} wayland";
          exec = ''${name} -platform "wayland;xcb"'';
          icon = name;
        };
        qtX11App = name: {
          name = "${name} X11";
          exec = ''${name} -platform "xcb"'';
          icon = name;
        };
        # Takes a list of executable names and makes wayland desktop entries for them
        makeElectronWaylandApps =
          appNames:
          (lib.listToAttrs (
            map (name: {
              name = "${name}Wayland";
              value = electronWaylandApp name;
            }) appNames
          ));
        makeQTWaylandApps =
          appNames:
          (lib.listToAttrs (
            map (name: {
              name = "${name}Wayland";
              value = qtWaylandApp name;
            }) appNames
          ));
        makeQTX11Apps =
          appNames:
          (lib.listToAttrs (
            map (name: {
              name = "${name}X11";
              value = qtX11App name;
            }) appNames
          ));
      in
      {
        godotSingleWindow = {
          name = "Godot 4 Single Window";
          genericName = "Godot 4 Single Window";
          exec = "godot4 --single-window";
        };
        steamGamescope = {
          name = "Steam Gamescope";
          genericName = "Steam";
          # -e enables steam integration, -f fullscreens the window by default
          exec = "gamescope -W 1920 -H 1080 --adaptive-sync -f -r 600 -e -- steam";
        };
      }
      // (makeElectronWaylandApps [
        "code"
        "codium"
        "vesktop"
      ])
      // (makeQTWaylandApps [
        "monero-wallet-gui"
      ])
      // (makeQTX11Apps [
        "eden"
      ]);
  };
  flake.nixosModules.desktop = { lib, config, pkgs, outputs, ... }: let
    pkgs-stable = import inputs.nixpkgs-stable { system = pkgs.stdenv.hostPlatform.system; config.allowUnfree = true; };
  in {
    #imports = [
    #  #inputs.hermes-agent.nixosModules.default
    #];
    environment.systemPackages = with pkgs; [
      prismlauncher
      dolphin-emu
      qbittorrent
      protonup-qt
      moonlight-qt
      qpwgraph
      libreoffice-qt
      libnotify # gives notify-send
      nano
      wget
      gnumake
      git
      git-lfs
      openssh
      fastfetch
      onefetch
      bat
      htop
      neo-cowsay
      inputs.queercat.defaultPackage.${system}
      powertop # Power usage inspector
      sl
      wl-clipboard
      tree
      unzip
      zip
      timidity # MIDI CLI player
      freepats # MIDI soundfont
      btrfs-progs
      distrobox
      pandoc
      pwvucontrol
      gparted
      tmux
      nextcloud-client
      mesa-demos # Has programs such as glxgears
      #adwaita-icon-theme # Just to be safe
      mpv
      imv
      perf # Performance metrics
      inputs.nix-index-database.packages.${system}.nix-index-with-db
      wireshark
      qemu
      nix-tree
      man-pages
      man-pages-posix
      # Is there a wine with better builtins?
      wineWow64Packages.waylandFull
      hunspell # Libreoffice spelling
      hunspellDicts.sv_SE # Swedish
      hunspellDicts.en_US # American
      hunspellDicts.en_GB-ise # English
      librewolf
      ungoogled-chromium
      thunderbird
      ffmpeg
      waypipe
      kdePackages.okular
      #davfs2
      scrcpy
      exfat
      rclone
      # Needed for gsettings programs to work, probably, maybe
      #gsettings-desktop-schemas
      gnome-calculator  # Still havn't found a better one
      #nix-search-cli  # Use nh search instead
      inputs.nix-versions.packages.${system}.default
      android-tools # adb
      lm_sensors
      steam-run
      # Hermes tui
      #inputs.hermes-agent.packages.${system}.default
      openssl # Hermes need this in PATH...
      kdePackages.kate
      kdePackages.kdenlive
      easyeffects
      poppler-utils # Needed for pdf RAG
      rssguard
      scrcpy
      krita
      kdePackages.filelight
      keepassxc
      appimage-run
      cantata
    ];

    # Overlay to replace nixos-unstable's XWayland with stable's
    #nixpkgs.overlays = [ (final: prev: {
    #  xwayland = pkgs-stable.xwayland;
    #}) ];

    programs.firejail.enable = true;

    # Slop
    #services.hermes-agent = {
    #  enable = true;
    #  addToSystemPackages = true;
    #  #environmentFiles = [ "/var/lib/hermes/env" ];
    #  configFile = /etc/hermes/config.yaml;
    #  #gateway.enable = true;
    #};
    #programs.hermes-agent.desktop.enable = true;

    #virtualisation.waydroid.enable = true;

    programs.gamemode = {
      enable = true;
      settings = {
        general = {
          renice = 10;
        };
      
        # Warning: GPU optimisations have the potential to damage hardware
        #gpu = {
        #  apply_gpu_optimisations = "accept-responsibility";
        #  gpu_device = 0;
        #  amd_performance_level = "high";
        #};
      
        custom = {
          start = "
            ${pkgs.kdePackages.baloo}/bin/balooctl6 suspend
            ${pkgs.libnotify}/bin/notify-send 'GameMode started'
          ";
          end = "
            ${pkgs.kdePackages.baloo}/bin/balooctl6 resume
            ${pkgs.libnotify}/bin/notify-send 'GameMode ended'
          ";
        };
      };
    };

    # Rescue kernel panics
    boot.crashDump.enable = true;

    # Might help plasma be a little more responsive
    boot.kernel.sysctl = {
      "vm.swappiness" = 10;
      "vm.vfs_cache_pressure" = 50;
    };
    services.power-profiles-daemon.enable = true;

    # GPG
    services.pcscd.enable = true;
    programs.gnupg.agent = {
      enable = true;
      pinentryPackage = pkgs.pinentry-curses;
      enableSSHSupport = true;
    };

    # Monitor brightness
    hardware.i2c.enable = true;

    # Development man-pages for packages
    documentation.dev.enable = true;

    programs.obs-studio = {
      enable = true;
      # v4l2 kernel modules
      enableVirtualCamera = true;
    };

    # Fwupd, firmware updater
    # fwupdmgr get-devices - to get devices
    # fwupdmgr refresh - to download metadata
    # fwupdmgr get-updates - to see which devices can be updated
    # fwupdmgr update - to update devices (now or at boot)
    services.fwupd.enable = true;

    # Input engines
    #i18n.inputMethod.ibus.engines = [
    #  pkgs.ibus-engines.mozc
    #];

    # Emulation 😈
    #virtualisation.libvirtd.enable = true;
    #programs.virt-manager.enable = true;

    # Open ports, for fun purposes
    networking.firewall.enable = false;

    # Fix Logseq bad old electron problem
    #nixpkgs.config.permittedInsecurePackages = [
    #  #"electron-20.3.12"
    #  #"electron-24.8.6"
    #  #"electron-25.9.0"
    #  #"freeimage-unstable-2021-11-01"
    #];
    #nixpkgs.overlays = [
    #  (
    #    final: prev: {
    #      logseq = prev.logseq.overrideAttrs (oldAttrs: {
    #        postFixup = ''
    #          makeWrapper ${prev.electron_20}/bin/electron $out/bin/${oldAttrs.pname} \
    #            --set "LOCAL_GIT_DIRECTORY" ${prev.git} \
    #            --add-flags $out/share/${oldAttrs.pname}/resources/app \
    #            --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations}}" \
    #            --prefix LD_LIBRARY_PATH : "${prev.lib.makeLibraryPath [ prev.stdenv.cc.cc.lib ]}"
    #        '';
    #      });
    #    }
    #  )
    #];

    # This makes these fonts available for applications
    fonts.packages =
      with pkgs;
      [
        # Fallback fonts
        #noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-color-emoji

        freefont_ttf # contains FreeSerif
        nerd-fonts.go-mono # contains GoMono

        #liberation_ttf
        #fira-code
        #fira-code-symbols
        #mplus-outline-fonts.githubRelease
        #dina-font
        #proggyfonts
        #orbitron
        #corefonts # Microsoft fonts
      ];
      #++ (builtins.filter lib.attrsets.isDerivation (builtins.attrValues pkgs.nerd-fonts));

    ## GPG / GnuPG
    #programs.gnupg.agent = {
    #  enable = true;
    #  # Enable the 'pinentryFlavor' in the DE specific config
    #  #enableSSHSupport = true;
    #};

    # Docker or podman is needed for distrobox, it seems that podman works better

    # Docker
    #virtualisation.docker = {
    #  enable = true;
    #  rootless = {
    #    enable = true;
    #    setSocketVariable = true;
    #  };
    #};

    # Wireshark
    programs.wireshark.enable = true;

    # Printing
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    services.printing = {
      enable = true;
      drivers = with pkgs; [
        cups-filters
        cups-browsed
      ];
    };
    services.ipp-usb.enable = true;

    # Firejail
    #programs.firejail.enable = true;

    ## Use encrypted cloudflare DNS
    #networking = {
    #  nameservers = [ "1.1.1.1" "::1" ];
    #  networkmanager.dns = "none";
    #};
    #services.dnscrypt-proxy2.enable = true;
    #systemd.services.dnscrypt-proxy2.serviceConfig = {
    #  StateDirectory = "dnscrypt-proxy";
    #};

    # Steam
    programs.steam = {
      enable = true;
      #remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      #dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    };
    hardware.steam-hardware.enable = true; # To enable steam controller etc.
    #nixpkgs.config.packageOverrides = pkgs: {
    #  steam = pkgs.steam.override {
    #    extraEnv = {
    #      MANGOHUD = "1";
    #    };
    #    extraPkgs =
    #      pkgs: with pkgs; [
    #        libXcursor
    #        libXi
    #        libXinerama
    #        libXScrnSaver
    #        libpng
    #        libpulseaudio
    #        libvorbis
    #        stdenv.cc.cc.lib
    #        libkrb5
    #        keyutils
    #        mesa-demos
    #      ];
    #  };
    #};
    environment.sessionVariables = {
      # Needed for gamescope to run in steam
      #ENABLE_VKBASALT = "1";
      # Always allow unfree nix packages :(
      NIXPKGS_ALLOW_UNFREE = "1";
    };

    # Use zen kernel
    #boot.kernelPackages = pkgs.linuxPackages_zen;

    # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

    # Configure network proxy if necessary
    # networking.proxy.default = "http://user:password@proxy:port/";
    # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

    # Enable networking
    networking.networkmanager.enable = true;

    # Set your time zone
    time.timeZone = "Europe/Stockholm";
    #services.automatic-timezoned.enable = true;
    #services.localtimed.enable = true;

    # Select internationalisation properties
    i18n.defaultLocale = "en_US.UTF-8";

    i18n.extraLocaleSettings = {
      LC_ADDRESS = "sv_SE.UTF-8";
      LC_IDENTIFICATION = "sv_SE.UTF-8";
      LC_MEASUREMENT = "sv_SE.UTF-8";
      LC_MONETARY = "sv_SE.UTF-8";
      LC_NAME = "sv_SE.UTF-8";
      LC_NUMERIC = "sv_SE.UTF-8";
      LC_PAPER = "sv_SE.UTF-8";
      LC_TELEPHONE = "sv_SE.UTF-8";
      LC_TIME = "sv_SE.UTF-8";
    };

    ## Enable the X11 windowing system.
    #services.xserver.enable = true;

    # Configure keymap in X11
    services.xserver = {
      xkb.layout = "us,se";
      xkb.variant = "";
    };

    # Enable sound with pipewire.
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      # If you want to use JACK applications, uncomment this
      jack.enable = true;

      #media-session.enable = true;
      wireplumber.enable = true;

      # Bigger buffers for less crackling
      extraConfig.pipewire."99-latency" = {
        "context.properties" = {
          "default.clock.rate" = 48000;
          "default.clock.quantum" = 256;
          "default.clock.min-quantum" = 128;
          "default.clock.max-quantum" = 1024;
        };
      };
      extraConfig.pipewire-pulse."99-pulse-latency" = {
        "stream.properties" = {
          pulse.min.req      = "128/48000";
          pulse.min.quantum  = "128/48000";
          pulse.min.frag     = "128/48000";
        };
      };
    };

    # Enable touchpad support (enabled default in most desktopManager).
    # services.xserver.libinput.enable = true;

    # Define a user account. Don't forget to set a password with ‘passwd’.
    #programs.zsh.enable = true;
    users.users.rakarake = {
      isNormalUser = true;
      description = "Rakarake";
      #shell = pkgs.zsh;
      extraGroups = [
        "networkmanager"
        # For sudo
        "wheel"
        "seat"
        # Adb: android debugging
        "adbusers"
        "docker"
        #"hermes"
        "wireshark"
        "davfs2"

        # For viritualization
        "libvirtd"
        "vboxusers"

        # Needed for xremap
        "uinput"
        "input"

        # RTS LAB
        "dialout"

        # Magic docker user.
        "docker"

        # For gamemode to be able to renice.
        "gamemode"
      ];
    };
    #users.groups.davfs2 = { };

    # Needed for xremap home-manager config to work
    #hardware.uinput.enable = true;

    ## Mullvad Service
    #services.mullvad-vpn.enable = true;
    #services.mullvad-vpn.package = pkgs.mullvad-vpn;

    # Enable the flatpak service
    services.flatpak.enable = true;
    fonts.fontDir.enable = true; # Fonts don't work otherwise?
    xdg.portal.enable = true;

    # Required for rclone to mount with systemd?
    #programs.fuse.userAllowOther = true;

    # Collect all the garbage automatically!
    #nix.gc = {
    #  automatic = true;
    #  dates = "weekly";
    #  options = "--delete-older-than 7d";
    #};

    # Some programs need SUID wrappers, can be configured further or are
    # started in user sessions.
    # programs.mtr.enable = true;

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "23.05"; # Did you read the comment?
  };
}
