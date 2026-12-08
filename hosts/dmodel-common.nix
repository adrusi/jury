{
  config,
  pkgs,
  inputs,
  lib,
  ...
}:
{
  # Shared configuration for dmodel workstations, layered on the generic
  # baseline in common.nix. Hardware/boot-specific bits live in the per-host
  # entrypoints:
  #   - kerapace.nix : bare-metal (boot, LUKS, bootloader, gdm/gnome)
  #   - chaos.nix    : systemd-nspawn container guest (greetd/sway), in the
  #                    private d_jury flake
  imports = [
    ./common.nix

    (import ../modules/home/pragmatapro.nix "autumn")

    # desktop shell per design/language.md; dimensions set below
    (import ../modules/home/sway-design.nix "autumn")

    (import ../modules/home/dmodel/module.nix "autumn")
    ../modules/system/fprintd.nix

    (import ../modules/home/atelier.nix "autumn")
  ];

  # Secret Service (org.freedesktop.secrets) provider, used by `rl` to fetch
  # the bws access token via secret-tool. Both hosts autologin, so PAM can't
  # unlock the keyring with a login password; the default collection must be
  # created with an empty password to auto-unlock.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  # --- docker ---
  virtualisation.docker = {
    storageDriver = "btrfs";
  };

  # --- home-manager ---

  home-manager.users.autumn = {
    home.packages = [
      pkgs.libsecret # secret-tool, for managing the keyring used by `rl`
      pkgs.google-cloud-sdk # this is needed so docker can authenticate to registries!
      (pkgs.writeShellApplication {
        name = "rl";
        runtimeInputs = [ pkgs.libsecret pkgs.bws ];
        text = ''
          BWS_ACCESS_TOKEN="$(secret-tool lookup service research-push-token account "$USER")" \
            exec bws run --project-id "207134e6-bd27-48cd-a405-b4420162470b" -- "$@"
        '';
      })
      pkgs.bws
      pkgs.slack
      pkgs.ripcord
      pkgs.awscli2
      pkgs.python314Packages.modal
    ];

    programs.git.settings.user.email = lib.mkForce "autumn@dmodel.ai";

    wayland.windowManager.sway.config.input."type:touchpad" = {
      tap = "enabled";
      dwt = "enabled";
    };

    programs.firefox.profiles.default.extensions.packages = [
      (pkgs.firefox-addons.buildFirefoxXpiAddon {
        pname = "golinks";
        version = "2.7.27";
        addonId = "teamgolinks@gmail.com";
        url = "https://addons.mozilla.org/firefox/downloads/file/4471234/golinks-2.7.27.xpi";
        sha256 = "sha256-s6Rw+Je936bd+tJQs4bm86y9ohKW4ndYZuAw+/BpaTM=";
        meta = with lib; {
          homepage = "https://www.golinks.io/";
          description = "Go links extension for Firefox.";
          license = licenses.unfree;
          platforms = platforms.all;
        };
      })
    ];

    services.kanshi.settings = [
      {
        profile.name = "office";
        profile.outputs = [
          {
            criteria = "BNQ BenQ GW2786TC ETR4S02935SL0";
            scale = 1.0;
            position = "168,0";
            mode = "1920x1080@60Hz";
          }
          {
            criteria = "eDP-1";
            scale = 1.0;
            position = "0,1080";
            mode = "2256x1504@59.999Hz";
          }
        ];
      }
    ];
  };

  # The design faces (DIN, Berkeley Mono) render better with light hinting
  # than with the full hinting pragmatapro.nix asks for.
  fonts.fontconfig.hinting.style = lib.mkForce "slight";

  # --- design language (design/language.md) ---

  # Light mode for work. Sizes are for the built-in 2256x1504 panel (~200 dpi)
  # at scale 1; the 1920x1080 external renders them larger. Gaps, frame and
  # rules follow roarke.
  design = {
    mode = "light";
    dims = {
      toolkitScale = 1.0;
      titleSize = 11;
      barSize = 14;
      barHeight = 28; # measured sway titlebar height at titleSize 11
      menuSize = 16;
      terminalSize = 11;
      readerSize = 12;
      editor = {
        buffer = 15;
        ui = 17;
        terminal = 15;
      };
      gaps = 4;
      frame = 1;
      selectionRule = {
        horizontal = 2;
        vertical = 3;
      };
      heavyRule = 2;
      titlebarPadding = {
        horizontal = 6;
        vertical = 4;
      };
      vtabWidth = 180;
      vtabPadding = 4;
      menuWidth = 640;
      menuHeight = 480;
      notificationWidth = 300;
      cursorSize = 24;
    };
  };

  system.stateVersion = "25.11";
}
