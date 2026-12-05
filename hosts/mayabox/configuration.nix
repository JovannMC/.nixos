{
  pkgs,
  inputs,
  lib,
  ...
}:

{
  imports = [
    ../../configuration.nix
    ./hardware-configuration.nix
    ./nvidia.nix

    ./home.nix
    ../../apps/keyboard-knob-remap.nix
    ../../apps/sunshine.nix
    ../../apps/fah.nix
    ../../apps/fah-idle.nix
  ];

  networking.hostName = "mayabox";

  eacnix = {
    enable = true;
    vendor = "bazzite";
    nvidia.enable = true;
    nvidia.flavor = "open";
    boot.addToBootOrder = true;
    boot.install = false;
  };

  specialisation.eac.configuration.boot.kernelParams = lib.mkForce [
    "amd_iommu=on"
    "lockdown=integrity"
    "intel_iommu=on"
    "iommu.passthrough=0"
    "root=fstab"
    "splash"
    "loglevel=4"
    "lsm=landlock,yama,bpf"
    "sysctl.kernel.kexec_load_disabled=1"
    "kexec=0"
  ];

  specialisation.eac.configuration = {
    environment.systemPackages = [ pkgs.easyanticheat_eos ];

    systemd.sockets.easyanticheat_eos = {
      description = "Easy Anti-Cheat (Epic Online Services) socket";
      documentation = [ "https://easy.ac" ];
      socketConfig.ListenSequentialPacket = "@easyanticheat_eos";
      wantedBy = [ "sockets.target" ];
      upheldBy = [ "sockets.target" ];
    };

    systemd.services.easyanticheat_eos = {
      description = "Easy Anti-Cheat (Epic Online Services)";
      documentation = [ "https://easy.ac" ];
      requires = [ "easyanticheat_eos.socket" ];
      startLimitIntervalSec = 10;
      startLimitBurst = 20;
      environment.EAC_MODE_SERVICE = "1";
      serviceConfig = {
        ExecStart = lib.getExe pkgs.easyanticheat_eos;
        Type = "notify";
        NotifyAccess = "main";
        NonBlocking = true;
        TimeoutStartSec = 10;
        StateDirectory = "easyanticheat_eos";
      };
    };
  };

  boot = {
    loader = {
      grub = {
        enable = true;
        devices = [ "nodev" ];
        efiSupport = true;
        minegrub-theme = {
          enable = true;
          splash = "100% Orange Juice!";
          background = "background_options/1.8  - [Classic Minecraft].png";
          boot-options-count = 3;
        };
      };

      efi.canTouchEfiVariables = true;
    };

    kernelParams = [
      "amd_iommu=on"
      "iommu=pt"
      "pcie_acs_override=downstream,multifunction"
    ];
  };

  # stolen :3
  # https://github.com/AnnoyingRain5/dotfiles/blob/f7ca4e42ee12234ddf40ef91755c58a2ea4dca13/hosts/Dragon/configuration.nix#L50
  specialisation = {
    nvk.configuration = {
      mayabox.nvidia.enable = false;
      services.xserver.videoDrivers = [
        "nouveau"
        "modesetting"
        "fbdev"
      ];
      boot.kernelParams = [
        "nouveau.config=NvGspRm=1"
        "module_blacklist=nvidia"
      ];
    };
  };

  virtualisation = {
    docker.enable = true;
    libvirtd = {
      enable = true;
      onBoot = "ignore";
      onShutdown = "shutdown";
    };
  };

  zramSwap = {
    enable = true;
    memoryPercent = 25;
    algorithm = "zstd";
    priority = 100;
  };

  # boot.kernel.sysctl."vm.swappiness" = 10;

  environment = {
    sessionVariables = {
      # grabbed these from https://github.com/psygreg/shader-booster/
      __GL_SHADER_DISK_CACHE_SIZE = "10000000000"; # 10GB
      MESA_SHADER_CACHE_MAX_SIZE = "10G";
    };

    etc."libinput/local-overrides.quirks" = {
      # please work
      text = ''
        [KillHighResScroll]
        MatchName=*
        AttrEventCode=-REL_WHEEL_HI_RES;-REL_HWHEEL_HI_RES;
      '';
    };

    systemPackages = with pkgs; [
      # editors
      micro
      blender
      libreoffice
      alcom
      unityhub
      sourcegit
      inkscape

      # command line utilities
      uxplay
      playerctl
      #wineWowPackages.stable
      #ineWowPackages.waylandFull
      wineWow64Packages.stable
      wineWow64Packages.waylandFull
      spotdl
      yt-dlp
      docker-compose
      libimobiledevice
      ifuse

      # games
      prismlauncher
      wayvr
      bs-manager
      sidequest
      inputs.parsecgaming.packages.x86_64-linux.parsecgaming
      slimevr
      dolphin-emu
      osu-lazer-bin
      ryubing
      mangohud
      mangojuice
      heroic

      # chat
      slack

      # other
      #brave
      # TODO: test ALL!!! the browser engines because why tf not, funny screenshot
      # prob need a windows vm for some - https://en.wikipedia.org/wiki/Browser_engine
      inputs.orion-browser.packages.${pkgs.system}.default
      (pkgs.callPackage ../../apps/davinci-resolve-paid.nix { })
      fahclient

      # utilities
      # gwe # no support for wayland
      #tuxclocker # broken - see https://github.com/NixOS/nixpkgs/issues/504637 & https://github.com/Lurkki14/tuxclocker/pull/107
      nvidia-vaapi-driver
      #pkgs.audiorelay
      # sonobus
      #lutris # broken due to openldap, don't need anyways - see https://github.com/NixOS/nixpkgs/issues/513245
      (symlinkJoin {
        name = "spectacle";
        paths = [
          (kdePackages.spectacle.override {
            tesseractLanguages = [ "eng" ];
          })
        ];
        buildInputs = [ makeWrapper ];
        postBuild = ''
          # "QT_QUICK_BACKEND" fixes EGL context errors on NVIDIA wayland (crashing on having heavy GPU apps open)
          # "LD_LIBRARY_PATH" with tesseract fixes OCR
          wrapProgram $out/bin/spectacle \
            --set QT_QUICK_BACKEND software \
            --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [ tesseract ]} \
        '';
      })
      passt

      # currently broken, discord_krisp moved?
      # -- FileNotFoundError: [Errno 2] No such file or directory: '/home/jovannmc/.config/discordcanary/0.0.871/modules/discord_krisp/discord_krisp.node'
      # discord lol
      # (
      #   let
      #     patch-krisp = writers.writePython3 "krisp-patcher" {
      #       libraries = with python3Packages; [
      #         capstone
      #         pyelftools
      #       ];
      #       flakeIgnore = [
      #         "E501"
      #         "F403"
      #         "F405"
      #       ];
      #     } (builtins.readFile ./apps/krisp-patcher.py); # thank you https://git.gay/amida/krisp-patcher/ and AnnoyingRains lmao
      #     binaryName = "DiscordCanary";
      #     node_module = "\\$HOME/.config/discordcanary/${discord-canary.version}/modules/discord_krisp/discord_krisp.node";
      #   in
      #   (discord-canary.override {
      #     withVencord = true;
      #     withOpenASAR = true;
      #   }).overrideAttrs
      #     (previousAttrs: {
      #       postInstall = previousAttrs.postInstall + ''
      #         wrapProgramShell $out/opt/${binaryName}/${binaryName} \
      #         --run "${patch-krisp} ${node_module}"
      #       '';
      #       passthru = removeAttrs previousAttrs.passthru [ "updateScript" ];
      #     })
      # )
    ];
  };

  programs = {
    ladybird.enable = true;
    servo.enable = true;

    steam = {
      enable = true;

      package = pkgs.steam.override {
        extraArgs = ''$(cat "$HOME/.config/steam/extra-args" 2>/dev/null || true)'';
      };

      extraCompatPackages = with pkgs; [
        proton-ge-bin
        proton-ge-rtsp-bin
        proton-rtsp-bin
        pkgs.steam-play-none
      ];
    };
    joycond-cemuhook.enable = true;
    gamemode.enable = true;

    kdeconnect.enable = true;
    virt-manager.enable = true;
  };

  # List services that you want to enable:
  services = {
    #
    # hardware / system stuff
    #

    # Enable CUPS to print documents.
    printing = {
      enable = true;
      drivers = [
        pkgs.hplipWithPlugin
      ];
    };

    pipewire = {
      alsa.support32Bit = true;
      extraConfig.pipewire."99-sample-rate" = {
        "context.properties" = {
          "default.clock.rate" = 44100;
          "default.clock.allowed-rates" = [ 44100 ];
          # "default.clock.rate" = 48000;
          # "default.clock.quantum" = 1024;
          # "default.clock.min-quantum" = 1024;
          # "default.clock.max-quantum" = 2048;
        };
      };
    };

    #
    # user stuff
    #
    wivrn = {
      enable = true;
      package = pkgs.wivrn.override { cudaSupport = true; };

      # openFirewall = true;
      # autoStart = true;

      # thank you LVRA discord for helping me fix my weird issue lmfao
      # "it could be that wivrn is writing an older path for oc and messing it up"
      # extraServerFlags = [ "--no-manage-active-runtime" ];

      # package = pkgs.wivrn.overrideAttrs (old: rec {
      #   version = "1e488a8a9c4be6fefae1fc63d9f23f65ebf53a06";
      #   src = pkgs.fetchFromGitHub {
      #     owner = "WiVRn";
      #     repo = "WiVRn";
      #     rev = version;
      #     hash = "sha256-acsxbb3XKzpCkZUtkL3jfpk7qoBc7LU+VtQ7bA6JMCc=";
      #   };
      # });
    };

    flatpak = {
      packages = [
        "org.vinegarhq.Sober"
        "com.dec05eba.gpu_screen_recorder"
        "com.github.tchx84.Flatseal"
      ];
    };

    cloudflared = {
      enable = true;
      tunnels = {
        "79bcf313-5f62-4996-9a29-d36a70461da1" = {
          credentialsFile = "/home/jovannmc/.cloudflared/79bcf313-5f62-4996-9a29-d36a70461da1.json"; # this needs to not be hardcoded lol
          default = "http_status:404";
          ingress = {
            "vertd.jovann.me" = "http://localhost:24153";
          };
        };
      };
    };

    tailscale.port = 41642;
  };

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/b1dc858d-6e15-4ae5-ac31-73d9cb9bcaae";
      fsType = "btrfs";
      options = [ "subvol=@" ];
    };
    "/boot" = {
      device = "/dev/disk/by-uuid/EC47-0639";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };

    "/mnt/storage" = {
      device = "/dev/disk/by-uuid/C408CF7F08CF6F4C";
      fsType = "ntfs";
    };

    "/mnt/editing" = {
      device = "/dev/disk/by-uuid/C6FE0F60FE0F47DF";
      fsType = "ntfs";
    };
  };
  swapDevices = [ { device = "/dev/disk/by-uuid/6766bdd8-c44c-4512-980c-c43087f8a98a"; } ];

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
  system.stateVersion = "25.05"; # Did you read the comment?
}
