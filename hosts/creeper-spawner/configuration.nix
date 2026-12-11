{
  system,
  inputs,
  outputs,
  pkgs,
  lib,
  ssh-keys,
  config,
  ...
}:

let
  # Open TCP/UDP ports
  publicPorts = {
    ssh = 22;
    http = 80;
    https = 443;

    wireguard = 51820;
    monero = 18080;
    moneroRpc = 18081;
    moneroZMQ = 18083;
    moeroP2Pool = 37889;
    moeroP2PoolMini = 37888;

    minecraft = 25565;
    minecraft-spruce = 1337;

    prt2 = 8002;
    prt3 = 8003;
    prt4 = 8004;
    prt5 = 8005;
  };

  # Ports only exposed to home/secret networks
  publicPrivatePorts = {
    tailscale = 4896;
  };

  localPorts = {
    graphana = 2344;
    prometheus = 9001;
    prometheusNodePort = 9002;
    jellyfin = 8096;
    bingbingo = 8097;
    forgejo = 8098;
    whiteboard = 3002;
  };

  # Hostnames
  hostnames = {
    website = "rakarake.xyz";
    nextcloud = "nextcloud.rakarake.xyz";
    forgejo = "git.rakarake.xyz";
    grafana = "grafana.rakarake.xyz";
    jellyfin = "jellyfin.rakarake.xyz";
    whiteboard = "whiteboard.rakarake.xyz";
    #akkoma = "akk.rakarake.xyz";
  };

in
{
  imports = [
    ./hardware-configuration.nix
    inputs.bingbingo.nixosModules.${system}.default
    #(outputs.extra.statefulServerTemplate {
    #  name = "minecraftserver1";
    #  description = "A stylish minecraft server";
    #  packages = [ pkgs.jdk21 ];
    #  path = /var/minecraftserver1;
    #})
    #(outputs.extra.statefulServerTemplate rec {
    #  name = "rfu";
    #  description = "lelz";
    #  packages = [ pkgs.dotnet-runtime_8 ];
    #  path = /var/${name};
    #})
    #(outputs.extra.statefulServerTemplate {
    #  name = "minecraftserverspruce";
    #  description = "A wooden minecraft server";
    #  packages = [ pkgs.jdk17 ];
    #  path = /var/minecraftserverspruce;
    #})
    (outputs.extra.statefulServerTemplate {
      name = "terrafirmagregz";
      description = "Terrafirmagreg modded minecraft server";
      packages = [ pkgs.jdk17 ];
      path = "/data/minecraft-servers/terrafirmagregz";
    })
  ];

  # Wireguard
  networking.wg-quick.interfaces = {
    wg0 = {
      address = [ "10.0.1.2" ];
      listenPort = publicPorts.wireguard;
      privateKeyFile = "/var/wireguard/private";
      peers = [
        {
          publicKey = "51IbR93F5mYmGz+GKG1GNgXtOsbMqkDbUkTArDTxOQo=";
          allowedIPs = [ "10.0.1.1" ];
          endpoint = "172.232.146.169:51820";
          persistentKeepalive = 25;
        }
        {
          publicKey = "xKZgJ3UiCVnMwiQzbUce00Zn8Dvza31RNce5WngYrF8=";
          allowedIPs = [ "10.0.1.69" ];
          persistentKeepalive = 25;
        }
      ];
    };
  };

  # Linux kernel version
  boot.kernelPackages = pkgs.linuxPackages_latest;

  #systemd.services.mount-data = {
  #  description = "Bcachefs data mount";
  #  script = "/run/current-system/sw/bin/mount -t bcachefs /dev/sda4:/dev/nvme0n1 /data";
  #  wantedBy = [ "multi-user.target" ];
  #  serviceConfig = {
  #    Type = "oneshot";
  #  };
  #};
  systemd.services.mount-nextcloud = {
    description = "Nextcloud data mount";
    script = "/run/current-system/sw/bin/mount --bind /data/nextcloud /var/lib/nextcloud";
    after = [ "mount-data.service" ];
    wantedBy = [ "nextcloud-setup.service" ];
    serviceConfig = {
      Type = "oneshot";
    };
  };
  systemd.services.mount-movies = {
    description = "Mount raka's movies to be accessible by Jellyfin";
    script = "/run/current-system/sw/bin/mount --bind /var/lib/nextcloud/data/Rakarake/files/Movies /var/Movies";
    after = [ "mount-data.service" ];
    wantedBy = [ "nextcloud-setup.service" ];
    serviceConfig = {
      Type = "oneshot";
    };
  };
  fileSystems = {
    "/data" = {
      enable = true;
      fsType = "btrfs";
      label = "data2";
    };
  };

  # Open ports
  networking.firewall.allowedTCPPorts = lib.attrsets.attrValues (publicPorts // publicPrivatePorts);
  networking.firewall.allowedUDPPorts = lib.attrsets.attrValues (publicPorts // publicPrivatePorts);

  # Utility programs
  environment.systemPackages = with pkgs; [
    vim
    neovim
    git
    wget
    unzip
    zip
    tree
    htop
    btop
    tmux
    bcachefs-tools
    fastfetch
    #cloudflared
    ffmpeg
    waypipe
    rsync
    p2pool
    xmrig
    monero-cli
    openssl
  ];

  # Fonts
  fonts.packages =
    with pkgs;
    [
      #noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-color-emoji
      #liberation_ttf
      #fira-code
      #fira-code-symbols
      #mplus-outline-fonts.githubRelease
      #dina-font
      #proggyfonts
      #corefonts # Microsoft fonts
      #ubuntu-classic
    ];
    #++ (builtins.filter lib.attrsets.isDerivation (builtins.attrValues pkgs.nerd-fonts));

  fonts.fontconfig = {
    defaultFonts = {
      serif = [ "Liberation Serif" ];
      sansSerif = [ "Ubuntu" ];
      monospace = [ "Ubuntu Mono" ];
    };
  };

  # SSH daemon
  services.openssh = {
    enable = true;
    settings.PasswordAuthentication = false;
    settings.KbdInteractiveAuthentication = false;
    ports = [ publicPorts.ssh ];
  };

  # Graphana
  services.grafana = {
    enable = true;
    #domain = "grafana.rakarake.xyz";
    settings.security.secret_key = "SW2YcwTIb9zpOOhoPsMm";
    settings.server = {
      http_port = localPorts.graphana;
      http_addr = "127.0.0.1";
      root_url = "https://rakarake.xyz/grafana";
      serve_from_sub_path = true;
    };
  };

  # Prometheus
  services.prometheus = {
    enable = true;
    port = localPorts.prometheus;
    exporters = {
      node = {
        enable = true;
        enabledCollectors = [ "systemd" ];
        port = localPorts.prometheusNodePort;
      };
    };
    scrapeConfigs = [
      {
        job_name = "creeper-gaming";
        static_configs = [
          {
            targets = [ "127.0.0.1:${toString localPorts.prometheusNodePort}" ];
          }
        ];
      }
    ];
  };

  # Jellyfin
  #nixpkgs.config.packageOverrides = pkgs: {
  #  vaapiIntel = pkgs.vaapiIntel.override { enableHybridCodec = true; };
  #};
  #services.jellyfin = {
  #  enable = true;
  #};

  # Nginx Config
  services.nginx = {
    enable = true;
    recommendedProxySettings = true;
    virtualHosts = {
      # Nextcloud
      ${hostnames.nextcloud} = {
        forceSSL = true;
        enableACME = true; # Let's encrypt TLS automated, not certbot
      };
      ${hostnames.whiteboard} = {
        forceSSL = true;
        enableACME = true; # Let's encrypt TLS automated, not certbot
        locations."/" = {
          proxyWebsockets = true;
          proxyPass = "http://localhost:${toString localPorts.whiteboard}";
        };
      };

      #${hostnames.jellyfin} = {
      #  forceSSL = true;
      #  enableACME = true;  # Let's encrypt TLS automated, not certbot
      #  locations."/" = {
      #    proxyPass = "http://localhost:${toString localPorts.jellyfin}";
      #    proxyWebsockets = true;
      #    recommendedProxySettings = true;
      #  };
      #};

      ${hostnames.forgejo} = {
        forceSSL = true;
        enableACME = true;
        extraConfig = ''
          client_max_body_size 16G;
        '';
        locations."/".proxyPass = "http://localhost:${toString localPorts.forgejo}";
      };

      #${hostnames.akkoma} = {
      #  forceSSL = true;
      #  enableACME = true;
      #  locations."/".proxyPass = "http://unix:/run/akkoma/socket";
      #};

      ${hostnames.website} = {
        # When not using cloudflare tunnel
        forceSSL = true;
        enableACME = true;

        # Homepage
        locations."/".root = "/var/www/${hostnames.website}/public";
        # Grafana stats visualizer
        locations."/grafana" = {
          proxyPass = "http://localhost:${toString localPorts.graphana}";
          proxyWebsockets = true;
          recommendedProxySettings = true;
        };
        locations."/bingbingo" = {
          proxyPass = "http://localhost:${toString localPorts.bingbingo}";
          proxyWebsockets = true;
          recommendedProxySettings = true;
        };
      };
    };
  };

  # Let's Encrypt
  security.acme = {
    acceptTerms = true;
    defaults.email = "raka@rakarake.xyz";
  };

  # Nextcloud at "/var/lib/nextcloud"
  services.nextcloud = {
    enable = true;
    package = pkgs.nextcloud35;
    hostName = hostnames.nextcloud;
    database.createLocally = true;
    autoUpdateApps.enable = true;
    config = {
      dbtype = "pgsql";
      #adminpassFile = "/etc/nextcloud-admin-pass";
    };
    # HTTPS only
    https = true;
    # Extra caching
    configureRedis = true;
    # Mail server for atuomatic "registration emails"
    settings = {
      mail_smtpmode = "sendmail";
      mail_sendmailmode = "pipe";
    };
    phpOptions = {
      # Bigger cache, nextcloud admin page complains without this
      "opcache.interned_strings_buffer" = "23";
      "ratelimit.protection.enabled" = "false";
    };
    #extraApps = {
    #  inherit (config.services.nextcloud.package.packages.apps) richdocuments;
    #};
  };
  environment.etc.ffmpeg = {
    source = "${pkgs.ffmpeg}/bin/ffmpeg";
    mode = "0555";
  };
  environment.etc.ffprobe = {
    source = "${pkgs.ffmpeg}/bin/ffprobe";
    mode = "0555";
  };

  # Nextcloud Whiteboard
  services.nextcloud-whiteboard-server = {
    enable = true;
    settings.NEXTCLOUD_URL = "https://${hostnames.nextcloud}";
    secrets = [ config.age.secrets.nextcloud-whiteboard-secret.path ];
  };
  age.secrets.nextcloud-whiteboard-secret = {
    file = ../../secrets/nextcloud-whiteboard-secret.age;
    owner = "nextcloud-whiteboard-server";
    group = "nextcloud-whiteboard-server";
  };

  # Bingbingo
  services.bingbingo = {
    enable = true;
    port = localPorts.bingbingo;
    subPath = "bingbingo";
  };

  # Forgeo
  services.forgejo = {
    enable = true;
    database.type = "postgres";
    lfs.enable = true;
    stateDir = "/data/forgejo";
    settings = {
      server = {
        DOMAIN = hostnames.forgejo;
        ROOT_URL = "https://${hostnames.forgejo}/";
        HTTP_PORT = localPorts.forgejo;
      };
      service.DISABLE_REGISTRATION = true;
      actions = {
        ENABLED = true;
        DEFAULT_ACTIONS_URL = "github";
      };
    };
  };

  # Postgres
  services.postgresql.package = pkgs.postgresql_19;
  services.postgresql.enable = true;

  # Monero, p2pool can be run using this node
  #monerod --rpc-bind-ip 0.0.0.0 --rpc-bind-port 18081 --confirm-external-bind --rpc-login monero:jxtTUdA4mHUOttW6Dqe7 --data-dir=/data/monero --zmq-pub tcp://0.0.0.0:18083 --out-peers 8 --in-peers 16 --add-priority-node=p2pmd.xmrvsbeast.com:18080 --add-priority-node=nodes.hashvault.pro:18080 --disable-dns-checkpoints --enable-dns-blocklist
  age.identityPaths = [ "/home/rakarake/.ssh/id_ed25519" ];
  age.secrets.monero-rpc-login = {
    file = ../../secrets/monero-rpc-login.age;
    owner = "monero";
    group = "monero";
  };

  systemd.services.monero-node = {
    enable = false;
    description = "Monero node 🐖";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = "monero";
      ExecStart = "${pkgs.monero-cli}/bin/monerod --non-interactive --config-file ${config.age.secrets.monero-rpc-login.path} --rpc-bind-ip 0.0.0.0 --rpc-bind-port 18081 --confirm-external-bind --data-dir=/data/monero --zmq-pub tcp://0.0.0.0:18083 --out-peers 8 --in-peers 16 --add-priority-node=p2pmd.xmrvsbeast.com:18080 --add-priority-node=nodes.hashvault.pro:18080 --disable-dns-checkpoints --enable-dns-blocklist";
      Restart = "always";
      SuccessExitStatus = [
        0
        1
      ];
    };
  };
  users.groups.monero = { };
  users.users.monero = {
    isSystemUser = true;
    description = "Monero user";
    group = "monero";
  };

  ## Akkoma
  #services.akkoma.enable = true;
  #services.akkoma.config = {
  #  ":pleroma" = {
  #    ":instance" = {
  #      name = "Freddyverse Central";
  #      description = "Personal fedi server 🍓";
  #      email = "raka@rakarake.xyz";
  #      registration_open = false;
  #    };
  #    "Pleroma.Web.Endpoint" = {
  #      url.host = hostnames.akkoma;
  #    };
  #    ":configurable_from_database" = true;
  #  };
  #};

  # Automatic backups
  systemd.timers."backup" = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 3:00:00";
      Persistent = true;
      Unit = "backup.service";
    };
  };
  systemd.services."backup" = {
    path = [ pkgs.openssh ];
    script = ''
      set -eu
      ${pkgs.rsync}/bin/rsync --delete --ignore-errors -Pav -e "${pkgs.openssh}/bin/ssh -p 8022" /data/  backup@rakarake.xyz:
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "rakarake";
    };
  };

  # Automatic backups
  systemd.timers."weekly-notice" = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "Sunday 10:00:00";
      Persistent = true;
      Unit = "weekly-notice.service";
    };
  };
  systemd.services."weekly-notice" = {
    path = [ pkgs.curl pkgs.bc ];
    script = config.age.secrets.weekly-notice.path;
    serviceConfig = {
      Type = "oneshot";
      User = "rakarake";
    };
  };
  age.secrets.weekly-notice = {
    file = ../../secrets/weekly-notice.age;
    mode = "700";
    owner = "rakarake";
    group = "users";
  };

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone
  #time.timeZone = "Europe/Stockholm";
  services.automatic-timezoned.enable = true;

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

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.motd = "Welcome, beware of hungry hippos 🦛";
  users.users.rakarake = {
    isNormalUser = true;
    description = "Rakarake";
    extraGroups = [
      "networkmanager"
      "wheel"
      "wireshark"
      "nextcloud"
      "forgejo"
      "monero"
      "jellyfin"
    ];
    openssh.authorizedKeys.keys = ssh-keys.rakarake;
  };

  nixpkgs.config.allowUnfree = true;
  system.stateVersion = "23.05";
}
