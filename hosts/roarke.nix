{
  config,
  pkgs,
  inputs,
  lib,
  modulesPath,
  ...
}:
{
  # Personal laptop (Intel Framework). No dmodel/work config here — just the
  # generic baseline from common.nix plus hardware and desktop glue.
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    ./common.nix

    (import ../modules/home/pragmatapro.nix "autumn")

    # desktop shell per design/language.md; dimensions set below
    (import ../modules/home/sway-design.nix "autumn")

    # agent-authored userstyles (personal machine only: styles can't be
    # synced to work machines)
    (import ../modules/home/atelier.nix "autumn")

    ../modules/system/berkeley-mono.nix
    ../modules/system/fprintd.nix
    ../modules/system/rdr2.nix
  ];

  # -- temporary --
  security.sudo = {
    enable = true;
    extraRules = [{
      users = [ "autumn" ];
      commands = [
        { command = "ALL"; options = [ "NOPASSWD" ]; }
      ];
    }];
  };

  # -- gaming --

  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  programs.gamescope.enable = true;
  programs.gamemode.enable = true;

  # input injection for agents driving games (wtype's keymaps confuse wine)
  programs.ydotool.enable = true;

  # --- hardware ---

  services.fwupd.enable = true;

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "thunderbolt"
    "nvme"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [
    "dm-snapshot"
    "cryptd"
  ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.plymouth = {
    enable = true;
    theme = "nixos-bgrt";
    themePackages = [ pkgs.nixos-bgrt-plymouth ];
    extraConfig = ''
      DeviceScale=1
    '';
  };

  # Enable "Silent boot"
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "udev.log_level=3"
    "systemd.show_status=auto"
  ];
  # Hide the OS choice for bootloaders.
  # It's still possible to open the bootloader list by pressing any key
  # It will just not appear on screen unless a key is pressed
  boot.loader.timeout = 0;

  services.displayManager.autoLogin = {
    enable = true;
    user = "autumn";
  };

  fileSystems."/" = {
    device = "/dev/mapper/roarke-nixroot";
    fsType = "ext4";
  };
  fileSystems."/boot" = {
    device = "/dev/disk/by-label/ESP";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };

  boot.initrd.luks.devices."pool".device = "/dev/nvme0n1p2";

  swapDevices = [ ];
  zramSwap.enable = true;

  hardware.cpu.intel.npu.enable = true;
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  # --- boot ---

  boot.loader = {
    efi.canTouchEfiVariables = true;
    systemd-boot = {
      enable = true;
      editor = false;
    };
  };

  # --- network ---

  networking.hostName = "roarke";
  networking.networkmanager.enable = true;

  services.mullvad-vpn.enable = true;

  # --- desktop ---

  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  home-manager.users.autumn = {
    home.packages = [ pkgs.mullvad-vpn pkgs.vintagestory ];

    wayland.windowManager.sway.config.input."type:touchpad" = {
      tap = "disabled";
      dwt = "disabled";
      click_method = "clickfinger";
      clickfinger_button_map = "lrm";
      middle_emulation = "enabled";
      drag = "disabled";
    };
  };

  # general-purpose fonts: fallback glyphs, web core fonts, and the rest of
  # the library (the design's own faces come with sway-design.nix)
  fonts.packages = [
    pkgs.noto-fonts
    pkgs.nerd-fonts.noto
    pkgs.noto-sans-condensed-static
    pkgs.corefonts
    pkgs.classic-fonts
    pkgs.jost
  ];

  # --- design language (design/language.md) ---

  # Dimensions in device pixels for the Framework's 2880x1920 13.5" panel.
  design = {
    mode = "dark";
    dims = {
      toolkitScale = 1.25;
      titleSize = 14;
      barSize = 18;
      barHeight = 37; # measured sway titlebar height at titleSize 14
      menuSize = 20;
      terminalSize = 12;
      readerSize = 16;
      editor = {
        buffer = 18;
        ui = 20;
        terminal = 18;
      };
      gaps = 6;
      frame = 1;
      selectionRule = {
        horizontal = 2;
        vertical = 3;
      };
      heavyRule = 2;
      titlebarPadding = {
        horizontal = 9;
        vertical = 6;
      };
      vtabWidth = 250;
      vtabPadding = 12;
      menuWidth = 800;
      menuHeight = 600;
      notificationWidth = 400;
      cursorSize = 36;
    };
  };

  # --- rpi pico development ---
  services.udev.extraRules = ''
    # Raspberry Pi Debug Probe (CMSIS-DAP)
    ATTRS{idVendor}=="2e8a", ATTRS{idProduct}=="000c", MODE="0660", GROUP="dialout", TAG+="uaccess"
  '';
  users.users.autumn.extraGroups = [ "dialout" ];

  # --- state versions (fresh install on 26.05) ---

  system.stateVersion = "26.05";
  home-manager.users.root.home.stateVersion = "26.05";
  home-manager.users.firefox.home.stateVersion = "26.05";
  home-manager.users.autumn.home.stateVersion = "26.05";
}
