{
  inputs = {
    self.submodules = true;

    pragmatapro = {
      url = ./assets/pragmatapro;
      flake = false;
    };

    flake-utils.url = "github:numtide/flake-utils";

    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # zen-browser.url = "github:adrusi/zen-browser-nix";

    nixcord = {
      url = "github:kaylorben/nixcord";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vscode-extensions = {
      url = "github:nix-community/nix-vscode-extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    swayfx = {
      url = "github:adrusi/swayfx/design-language";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-sway-favicon = {
      url = "github:adrusi/firefox-sway-favicon";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # agent-authored userstyles: the signed extension, its native host, the CLI
    atelier = {
      url = "github:adrusi/atelier";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{
      nixpkgs,
      flake-utils,
      vscode-extensions,
      ...
    }:
    let
      localPackagesOverlay = final: _prev: {
        pragmatapro-font = import ./packages/pragmatapro.nix {
          pkgs = final;
          inherit inputs;
        };
        berkeley-mono-font = import ./packages/berkeley-mono.nix {
          pkgs = final;
          inherit inputs;
        };
        classic-fonts = import ./packages/classic-fonts.nix {
          pkgs = final;
          inherit inputs;
        };
        d-din-font = import ./packages/d-din-font.nix {
          pkgs = final;
          inherit inputs;
        };
        ff-din-font = import ./packages/ff-din-font.nix {
          pkgs = final;
          inherit inputs;
        };
        obsidian-git = import ./packages/obsidian-git.nix { pkgs = final; };
        obsidian-lesswrong-theme = import ./packages/obsidian-lesswrong-theme.nix { pkgs = final; };
        obsidian-catppuccin-theme = import ./packages/obsidian-catppuccin-theme.nix { pkgs = final; };
        notable-firefox-addon = import ./packages/notable.nix { pkgs = final; inherit inputs; };
        claude-desktop = import ./packages/claude-desktop.nix { pkgs = final; };
        noto-sans-condensed-static = import ./packages/noto-condensed.nix { pkgs = final; };
      };
      # Everything that wants sway (the NixOS and home-manager sway modules,
      # grimshot, ...) gets the swayfx fork instead of building stock sway.
      swayfxOverlay = final: _prev: {
        sway-unwrapped = inputs.swayfx.packages.${final.stdenv.hostPlatform.system}.default;
      };
      overlays = [
        localPackagesOverlay
        swayfxOverlay
        inputs.firefox-addons.overlays.default
      ];

      # Per-user modules: each is a function from a username to a NixOS module
      # configuring that user's home-manager profile.
      userModules = {
        atelier = import ./modules/home/atelier.nix;
        bitwarden = import ./modules/home/bitwarden.nix;
        chromium = import ./modules/home/chromium.nix;
        claude = import ./modules/home/claude.nix;
        direnv = import ./modules/home/direnv.nix;
        discord = import ./modules/home/discord.nix;
        firefox = import ./modules/home/firefox.nix;
        ghostty = import ./modules/home/ghostty.nix;
        git = import ./modules/home/git.nix;
        kak = import ./modules/home/kak/module.nix;
        mpv = import ./modules/home/mpv.nix;
        obsidian = import ./modules/home/obsidian.nix;
        pragmatapro = import ./modules/home/pragmatapro.nix;
        ssh = import ./modules/home/ssh.nix;
        sway = import ./modules/home/sway.nix;
        sway-design = import ./modules/home/sway-design.nix;
        vscode = import ./modules/home/vscode.nix;
        zathura = import ./modules/home/zathura.nix;
        zed = import ./modules/home/zed.nix;
        zen = import ./modules/home/zen.nix;
        zsh = import ./modules/home/zsh.nix;
      };

      nixosModules = {
        # overlays and nixpkgs config every host built from this flake gets
        base = {
          nixpkgs.overlays = overlays;
          nixpkgs.config.allowUnfree = true;
        };

        # graphical-host baseline
        common = ./hosts/common.nix;

        design = ./modules/design/options.nix;

        # system modules
        berkeley-mono = ./modules/system/berkeley-mono.nix;
        chromium = ./modules/system/chromium.nix;
        firefox = ./modules/system/firefox.nix;
        fprintd = ./modules/system/fprintd.nix;
        git = ./modules/system/git.nix;
        haskell = ./modules/system/haskell.nix;
        keyd = ./modules/system/keyd.nix;
        mpv = ./modules/system/mpv.nix;
        nix-store = ./modules/system/nix-store.nix;
        obsidian = ./modules/system/obsidian.nix;
        pragmatapro = ./modules/system/pragmatapro.nix;
        rdr2 = ./modules/system/rdr2.nix;
        sway = ./modules/system/sway.nix;
        zen = ./modules/system/zen.nix;
        zsh = ./modules/system/zsh.nix;
      };

      # This flake's modules expect its inputs as the `inputs` specialArg, so
      # hosts defined in other flakes (d_jury) build through this too.
      mkNixos =
        {
          modules,
          specialArgs ? { },
        }:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; } // specialArgs;
          modules = [ nixosModules.base ] ++ modules;
        };
    in
    {
      inherit nixosModules;
      lib = { inherit mkNixos userModules; };

      # personal laptop
      nixosConfigurations.roarke = mkNixos { modules = [ ./hosts/roarke.nix ]; };

      # work hosts (chaos, east) live in the private d_jury flake, built on
      # the exports above
    }
    // flake-utils.lib.eachDefaultSystem (
      system:
      let
        # pkgs = nixpkgs.legacyPackages.${system};
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
      in
      {
        devShells.default = (
          import ./shell.nix {
            inherit pkgs inputs;
          }
        );
      }
    );
}
