# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  config,
  pkgs,
  inputs,
  ...
}:

{
  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      substituters = [
        "https://cache.nixos-cuda.org"
        #"https://attic.xuyh0120.win/lantian"
      ];
      trusted-public-keys = [
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
        "lantian:EeAUQ+W+6r7EtwnmYjeVwx5kOGEBpjlBfPlzGlTNvHc="
      ];
      #max-jobs = 4;
      #cores = 2;
    };

    optimise.automatic = true;
  };

  boot = {
    loader.efi.efiSysMountPoint = "/boot";

    # for OBS virtual camera
    extraModulePackages = with config.boot.kernelPackages; [ v4l2loopback ];
    extraModprobeConfig = ''
      options v4l2loopback devices=1 video_nr=1 card_label="OBS Cam" exclusive_caps=1
    '';

    plymouth = {
      enable = true;
      plymouth-minecraft-theme.enable = true;
    };
  };

  security = {
    polkit.enable = true;
    rtkit.enable = true;
  };

  networking = {
    # Pick only one of the below networking options.
    # wireless.enable = true;  # Enables wireless support via wpa_supplicant.
    networkmanager.enable = true; # Easiest to use and most distros use this by default.
    networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
    nameservers = [
      "192.168.1.69" # AdGuard Home
      "1.1.1.1"
    ];
  };

  # Set your time zone.
  time.timeZone = "Asia/Qatar";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  hardware = {
    bluetooth = {
      enable = true; # enables support for Bluetooth
      powerOnBoot = true; # powers up the default Bluetooth controller on boot
      settings = {
        General = {
          Experimental = true;
        };
      };
    };
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.jovannmc = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "vboxusers"
      "dialout"
      "libvirtd"
      "input"
    ];
    shell = pkgs.zsh;
    #packages = with pkgs; [
    #];
  };

  nixpkgs.config = {
    allowUnfree = true;
    nvidia.acceptLicense = true;
    permittedInsecurePackages = [
      "olm-3.2.16"
      "openssl-1.1.1w"
      "ladybird-0-unstable-2026-06-05"
      "sidequest-1.4.1"
    ];
  };

  # smb shares
  fileSystems =
    let
      smbOptions = [
        "credentials=/home/jovannmc/.smbcredentials"
        "uid=1000"
        "gid=100"
        "iocharset=utf8"
        "file_mode=0644"
        "dir_mode=0755"
        "actimeo=30"
        "soft"
        "nofail"
        "_netdev"
        "x-systemd.automount"
        "noauto"
        "x-systemd.after=network-online.target"
        "x-systemd.idle-timeout=300"
        "x-systemd.device-timeout=5s"
        "x-systemd.mount-timeout=5s"
      ];
    in
    {
      "/mnt/maya" = {
        device = "//192.168.1.69/maya";
        fsType = "cifs";
        options = smbOptions;
      };
      "/mnt/public" = {
        device = "//192.168.1.69/public";
        fsType = "cifs";
        options = smbOptions;
      };
    };

  environment = {
    variables = {
      GAY = "maya";
    };
    sessionVariables = {
      # issue with gpu accel on wayland: https://github.com/electron/electron/issues/45862 & https://github.com/NixOS/nixpkgs/issues/382612
      # thanks chromium (https://issues.chromium.org/issues/396434686)
      # ^ above is old, commenting out below was the fix to it
      NIXOS_OZONE_WL = "1"; # force electron apps to run on wayland
      STEAM_EXTRA_COMPAT_TOOLS_PATHS = "\${HOME}/.steam/root/compatibilitytools.d";
      ADB_LIBUSB = "0"; # adb broken - see https://github.com/nmeum/android-tools/issues/153
    };

    interactiveShellInit = ''
      unset SSH_AGENT_PID
      if [ "''${gnupg_SSH_AUTH_SOCK_by:-0}" -ne $$ ]; then
        export SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)"
      fi
      export GPG_TTY=$(tty)
      gpg-connect-agent updatestartuptty /bye >/dev/null
    '';

    # List packages installed in system profile. To search, run:
    # $ nix search wget
    systemPackages = with pkgs; [
      # programming
      python3
      nodejs
      corepack
      bun
      gnumake
      gcc
      undollar
      jetbrains-toolbox
      jdk17

      # editors
      (vscode.overrideAttrs (prev: {
        preFixup = (prev.preFixup or "") + ''
          gappsWrapperArgs+=(--prefix LD_LIBRARY_PATH : ${pkgs.openssl.out}/lib)
        '';
      }))
      audacity
      github-desktop

      # command line utilities
      wget
      git
      nixfmt
      btop
      fastfetch
      hyfetch
      pciutils # gpu support for hyfetch.. even though it is in hyfetch's nix expression
      scrcpy
      zsh-you-should-use
      (ffmpeg-full.override {
        withOpengl = true;
        withRtmp = true;
      })
      busybox
      winetricks
      p7zip # for unity hub, actually install support lmao
      exiftool
      unrar
      rclone
      inputs.nix-alien.packages.${system}.default
      autojump
      tmux
      dig
      micro
      jq
      ripgrep
      file
      parallel
      zsh-autocomplete
      bubblewrap
      socat
      ollama
      efibootmgr
      mokutil

      # chat
      vesktop
      arrpc
      telegram-desktop
      signal-desktop
      element-desktop
      inputs.nixpkgs-sable-desktop.legacyPackages.${pkgs.system}.sable-desktop

      # networking
      qbittorrent
      proton-vpn
      android-tools

      # other
      inputs.helium.packages.${system}.default
      vlc
      filezilla
      spotify
      nixd
      firefoxpwa
      cifs-utils

      # utilities
      gparted
      fsearch
      pinta
      qdirstat
      kdePackages.kalk
      kdePackages.dragon
      kdePackages.gwenview
      kdePackages.kimageformats
      (kdePackages.spectacle.override {
        tesseractLanguages = [ "eng" ];
      })
      remmina
      localsend
      moonlight-qt
      yubioath-flutter
      handbrake
      easyeffects
      losslesscut-bin
      qpwgraph
      netpeek
      tigervnc
      (discord-canary.override {
        withVencord = true;
      })
      peazip
      kdePackages.kleopatra

      (easyeffects.overrideAttrs {
        rnnoise =
          (rnnoise.override {
            modelUrl = "https://media.xiph.org/rnnoise/models/rnnoise_data-0a8755f8e2d834eff6a54714ecc7d75f9932e845df35f8b59bc52a7cfe6e8b37.tar.gz";
            modelHash = "sha256-CodV+OLYNO/2pUcU7MfXX5ky6EXfNfi1m8UqfP5uizc=";
          }).overrideAttrs
            {
              src = fetchFromGitLab {
                domain = "gitlab.xiph.org";
                owner = "xiph";
                repo = "rnnoise";
                rev = "70f1d256acd4b34a572f999a05c87bf00b67730d";
                sha256 = "sha256-fkSy7Sqnx0yLfGLciHf8PaptzFVzFAeRrhE4R5z8hSw=";
              };
              patches = [ ];
            };
      })
    ];
  };

  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.kdePackages.xdg-desktop-portal-kde
      pkgs.xdg-desktop-portal
    ];
  };

  programs = {
    pay-respects.enable = true;
    nix-index.enable = true;
    noisetorch.enable = true;
    ssh.startAgent = true;
    openvpn3.enable = true;
    nix-ld.enable = true;

    nh = {
      enable = true;
      clean.enable = true;
      clean.extraArgs = "--delete-older-than 30d --keep";
      flake = "/home/jovannmc/.nixos"; # sets NH_OS_FLAKE variable for you
    };

    firefox = {
      enable = true;
      package = pkgs.librewolf;
      nativeMessagingHosts.packages = [ pkgs.firefoxpwa ];
    };

    zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestions.enable = true;
      syntaxHighlighting.enable = true;
      histSize = 10000;

      shellAliases = {
        ll = "ls -l";
        update = "nh os switch";
        update-flake = "nix flake update";
        upgrade-flake = "nix flake update && nh os switch";
        upgrade-nixpkgs = "nix flake update nixpkgs && nh os switch";
        upgrade-kernel = "nix flake update nix-cachyos-kernel && nh os switch";
        nano = "micro";
        nixos-rebuild = "nh os";
      };

      ohMyZsh = {
        enable = true;
        plugins = [
          "git"
          "dirhistory"
          "history"
          "direnv"
          "timer"
          "autojump"
        ];
        theme = "robbyrussell";
      };
    };
    git = {
      enable = true;
      lfs.enable = true;
      config = {
        user.name = "JovannMC";
        user.email = "hello@jovann.me";
        commit.gpgsign = true;
        tag.gpgsign = true;
      };
    };

    spicetify =
      let
        spicePkgs = inputs.spicetify-nix.legacyPackages.${pkgs.system};
      in
      {
        enable = true;

        enabledExtensions = with spicePkgs.extensions; [
          adblock
          shuffle # shuffle+ (special characters are sanitized out of extension names)
          fullAlbumDate
          skipStats
          songStats
          showQueueDuration
          history
          volumePercentage
          beautifulLyrics
        ];
        enabledCustomApps = with spicePkgs.apps; [
          newReleases
          ncsVisualizer
          marketplace
        ];
        enabledSnippets = with spicePkgs.snippets; [
          pointer
          smoothProgressBar
          oneko
        ];

        theme = spicePkgs.themes.catppuccin;
        colorScheme = "mocha";
      };

    # Some programs need SUID wrappers, can be configured further or are
    # started in user sessions.
    # programs.mtr.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = false;
    };

    appimage = {
      enable = true;
      binfmt = true;
    };

    obs-studio = {
      enable = true;

      package = (
        pkgs.obs-studio.override {
          cudaSupport = true;
        }
      );

      plugins = with pkgs.obs-studio-plugins; [
        wlrobs
        obs-backgroundremoval
        obs-pipewire-audio-capture
        #obs-dvd-screensaver
        obs-freeze-filter
        obs-multi-rtmp
        obs-media-controls
        obs-vkcapture
        #waveform
      ];
    };

    gnome-disks.enable = true;
    wireshark.enable = true;
    direnv.enable = true;

    zoom-us.enable = true;
  };

  # List services that you want to enable:
  services = {
    #
    # hardware / system stuff
    #

    # Enable the X11 windowing system.
    xserver.enable = true;

    desktopManager.plasma6.enable = true;
    displayManager = {
      sddm = {
        enable = true;
        theme = "minesddm";
      };
      sddm.wayland.enable = false;
      defaultSession = "plasma";
      autoLogin.enable = true;
      autoLogin.user = "jovannmc";
    };

    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };

    # Enable sound.
    pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
    };

    resolved = {
      enable = false;
      # settings.Resolve = {
      #   Domains = [ "~." ];
      #   DNSSEC = "true";
      #   DNSOverTLS = "true";
      #   DNS = "192.168.1.69";
      #   FallbackDNS = [
      #     "1.1.1.1#one.one.one.one"
      #     "1.0.0.1#one.one.one.one"
      #   ];
      #   DNSStubListener = "no";
      # };
    };
    openssh.enable = true;
    blueman.enable = true;

    #
    # user stuff
    #
    sunshine = {
      enable = true;
      autoStart = true;
      capSysAdmin = true;
      openFirewall = true;
    };
    joycond.enable = true;

    mullvad-vpn = {
      enable = true;
      gui.enable = true;
    };

    tailscale.enable = true;
    # zerotierone.enable = true;
    #logmein-hamachi.enable = true;
    flatpak.enable = true;

    # usbmuxd = {
    #   enable = true;
    #   package = pkgs.usbmuxd2;
    # };

    cloudflare-warp = {
      enable = true;
      openFirewall = true;
    };
  };

  systemd.packages = with pkgs; [ arrpc ];
  systemd.services.tailscale-mullvad-exclude = {
    description = "Exclude Tailscale traffic from Mullvad";

    after = [
      "mullvad-daemon.service"
      "tailscaled.service"
    ];

    wants = [
      "mullvad-daemon.service"
      "tailscaled.service"
    ];

    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };

    script = ''
      ${pkgs.nftables}/bin/nft -f - <<'EOF'
      table inet tailscale {
        chain input {
          type filter hook input priority -100;
          policy accept;

          ip saddr 100.64.0.0/10 \
            ct mark set 0x00000f41 \
            meta mark set 0x6d6f6c65;
        }

        chain output {
          type route hook output priority -100;
          policy accept;

          ip daddr 100.64.0.0/10 \
            ct mark set 0x00000f41 \
            meta mark set 0x6d6f6c65;
        }
      }
      EOF
    '';
  };

  networking = {
    firewall = {
      enable = false;
    };
    nftables = {
      enable = true;
    };
  };
}
