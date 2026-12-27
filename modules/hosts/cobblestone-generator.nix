# Desktop PC
{ inputs, self, ... }: {
  flake.nixosConfigurations.cobblestone-generator = inputs.nixpkgs-unstable.lib.nixosSystem {
    modules = [
      self.nixosModules.cobblestone-generator
      self.nixosModules.cobblestone-generator-hardware
    ];
  };

  flake.homeModules.cobblestone-generator = { lib, pkgs, ...}: {
     imports = [
       self.homeModules.global
       self.homeModules.desktop
       self.homeModules.styling
       self.homeModules.kde
     ];
     home.stateVersion = "23.05";
     home.username = "rakarake";
     home.homeDirectory = "/home/rakarake";

     stylix.autoEnable = lib.mkForce false;
     xdg.mimeApps.enable = lib.mkForce false;
  };

  flake.nixosModules.cobblestone-generator = { pkgs, ... }: {
    imports = [
      self.nixosModules.global
      self.nixosModules.desktop
      self.nixosModules.kde
      inputs.home-manager-unstable.nixosModules.home-manager
      inputs.eden.nixosModules.default
    ];

    # Makes home-manager use the "global" pkgs
    home-manager.useGlobalPkgs = true;
    # Makes installed user packages available to other users
    home-manager.useUserPackages = true;
    home-manager.users.rakarake = self.homeModules.cobblestone-generator;

    networking.hostName = "cobblestone-generator";

    # Switch emulator
    programs.eden = {
      enable = true;
    };

    # Remote play
    #services.sunshine = {
    #  enable = true;
    #  autoStart = true;
    #  #capSysAdmin = true;
    #  openFirewall = true;
    #  settings = {
    #    capture = "wlr";
    #  };
    #};
    #users.users.rakarake = {
    #  extraGroups = [ "uinput" ];
    #};

    # Linux kernel package
    #boot.kernelPackages = pkgs.linuxPackages_latest;

    # Lact GPU
    services.lact.enable = true;

    # Enable SSD trimming
    services.fstrim = {
      enable = true;
      interval = "weekly"; # the default
    };

    # Wireguard
    networking.firewall.allowedTCPPorts = [ 51820 ];
    networking.firewall.allowedUDPPorts = [ 51820 ];
    networking.wg-quick.interfaces = {
      wg0 = {
        address = [ "10.0.1.4" ];
        listenPort = 51820;
        privateKeyFile = "/var/wireguard/private";
        peers = [
          {
            publicKey = "51IbR93F5mYmGz+GKG1GNgXtOsbMqkDbUkTArDTxOQo=";
            allowedIPs = [ "10.0.1.1" ];
            endpoint = "172.232.146.169:51820";
            persistentKeepalive = 25;
          }
        ];
      };
    };

    # Needed for network discovery
    services.avahi.enable = true;
    services.avahi.publish.enable = true;
    services.avahi.publish.userServices = true;

    # Desktop specific packages
    environment.systemPackages = with pkgs; [
      #lact  # GPU monitor/overclocking
      gpu-screen-recorder-gtk
      #pkgs-unstable.ollama-rocm
      umr
    ];
    programs.gpu-screen-recorder = {
      enable = true;
      #ui.enable = true; # For overlay
    };

    # Bootloader
    boot.loader.systemd-boot.enable = true;
    boot.loader.efi.canTouchEfiVariables = true;
  };

  flake.nixosModules.cobblestone-generator-hardware = { config, lib, pkgs, modulesPath, ... }: {
    imports =
      [ (modulesPath + "/installer/scan/not-detected.nix")
      ];

    boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" "sd_mod" ];
    boot.initrd.kernelModules = [ ];
    boot.kernelModules = [ "kvm-amd" ];
    boot.extraModulePackages = [ ];

    fileSystems."/" =
      { device = "/dev/disk/by-uuid/711bb22c-5061-4810-bb69-4827a49e3729";
        fsType = "ext4";
      };

    fileSystems."/boot" =
      { device = "/dev/disk/by-uuid/82AF-2BF1";
        fsType = "vfat";
        options = [ "fmask=0022" "dmask=0022" ];
      };

    swapDevices =
      [ { device = "/dev/disk/by-uuid/a270be17-3c61-4f76-8880-b79c1bffcff1"; }
      ];

    # Enables DHCP on each ethernet and wireless interface. In case of scripted networking
    # (the default) this is the recommended approach. When using systemd-networkd it's
    # still possible to use this option, but it's recommended to use it in conjunction
    # with explicit per-interface declarations with `networking.interfaces.<interface>.useDHCP`.
    networking.useDHCP = lib.mkDefault true;
    # networking.interfaces.enp3s0.useDHCP = lib.mkDefault true;
    # networking.interfaces.vboxnet0.useDHCP = lib.mkDefault true;
    # networking.interfaces.wg0.useDHCP = lib.mkDefault true;
    # networking.interfaces.wlp7s0.useDHCP = lib.mkDefault true;

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  };
}
