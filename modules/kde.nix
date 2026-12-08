{ inputs, ... }: let
  overlay = [
    (final: prev: {
      kdePackages = prev.kdePackages.overrideScope (
        kdeFinal: kdePrev: {
          plasma-workspace = let
            basePkg = kdePrev.plasma-workspace;
            xdgdataPkg = final.stdenv.mkDerivation {
              name = "${basePkg.name}-xdgdata";
              buildInputs = [basePkg];
              dontUnpack = true;
              dontFixup = true;
              dontWrapQtApps = true;
              installPhase = ''
                mkdir -p $out/share
                ( IFS=:
                  for DIR in $XDG_DATA_DIRS; do
                    if [[ -d "$DIR" ]]; then
                      cp -r $DIR/. $out/share/
                      chmod -R u+w $out/share
                    fi
                  done
                )
              '';
            };
            derivedPkg = basePkg.overrideAttrs {
              preFixup = ''
                for index in "''${!qtWrapperArgs[@]}"; do
                  if [[ ''${qtWrapperArgs[$((index+0))]} == "--prefix" ]] && [[ ''${qtWrapperArgs[$((index+1))]} == "XDG_DATA_DIRS" ]]; then
                    unset -v "qtWrapperArgs[$((index+0))]"
                    unset -v "qtWrapperArgs[$((index+1))]"
                    unset -v "qtWrapperArgs[$((index+2))]"
                    unset -v "qtWrapperArgs[$((index+3))]"
                  fi
                done
                qtWrapperArgs=("''${qtWrapperArgs[@]}")
                qtWrapperArgs+=(--prefix XDG_DATA_DIRS : "${xdgdataPkg}/share")
                qtWrapperArgs+=(--prefix XDG_DATA_DIRS : "$out/share")
              '';
            };
          in
            derivedPkg;
        }
      );
    })
  ];
in {
  flake.nixosModules.kde = { lib, system, config, pkgs, ... }: {
    nixpkgs.overlays = overlay;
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
      scrcpy
    ];
  };
  flake.homeModules.kde = { pkgs, ... }: {
    nixpkgs.overlays = overlay;
    #imports = [
    #  inputs.plasma-manager.homeModules.plasma-manager
    #];
    home.packages = with pkgs; [
      rofi
      vlc
    ];
  };
}

