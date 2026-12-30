{ inputs, ... }: {
  flake.nixosModules.kde = { lib, system, config, pkgs, ... }: {
    imports = [ inputs.laminix.nixosModules.default ];
    environment.laminix.enable = true;
    ##environment.laminix.pruneProfiles = true;
    environment.laminix.packages = [
      "krita"
      "prismlauncher"
      "kdePackages.kdeconnect-kde"
      "prismlauncher"
      "dolphin-emu"
      "qbittorrent"
      "protonup-qt"
      "moonlight-qt"
      "qpwgraph"
      "libreoffice-qt"
      "easyeffects"
      "keepassxc"
    ];
    services = {
      desktopManager.plasma6.enable = true;
      displayManager.plasma-login-manager.enable = true;
    };   
    hardware.bluetooth = {
      enable = true;
      powerOnBoot = false;
    };

    environment.systemPackages = with pkgs; [
      kdePackages.oxygen
      kdePackages.oxygen-icons
      kdePackages.kdeconnect-kde
      tesseract
      kdePackages.kaccounts-providers
      kdePackages.kaccounts-integration
      kdePackages.kfind
      brightnessctl  # Laptop brightness
      ddcutil        # Monitor brightness
      tesseract      # Image text recognition
    ];
  };
  flake.homeModules.kde = { pkgs, ... }: {
    #imports = [
    #  inputs.plasma-manager.homeModules.plasma-manager
    #];
    home.packages = with pkgs; [
      rofi
      vlc
    ];
  };
}

