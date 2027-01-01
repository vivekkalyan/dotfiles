{
  description = "User-space setup via Home Manager + nix-darwin";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager.url = "github:nix-community/home-manager/release-26.11";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    health.url = "git+ssh://git@github.com/vivekkalyan/health.git";
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, nix-darwin, health, ... }:
  let
    darwinSystem = "aarch64-darwin";
    linuxSystem = "x86_64-linux";
    nixpkgsConfig = {
      allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [
        "claude-code"
        "cursor-cli"
        "kimi-code"
        "obsidian-headless"
        "pi-coding-agent"
      ];
    };

    mkOverlay = system:
      let
        unstable = import nixpkgs-unstable {
          inherit system;
          config = nixpkgsConfig;
        };
      in final: _prev: {
        codex = final.callPackage ./packages/codex-bin.nix { };
        cursor-cli = final.callPackage ./packages/cursor-cli.nix { cursor-cli = unstable.cursor-cli; };
        gh = unstable.gh;
        health = health.packages.${system}.health;
        herdr = unstable.herdr;
        kimi-code = final.callPackage ./packages/kimi-code-bin.nix { };
        obsidian-headless = final.callPackage ./packages/obsidian-headless.nix { pnpm_10 = unstable.pnpm_10; };
        paseo = final.callPackage ./packages/paseo-bin.nix { };
        claude-code = final.callPackage ./packages/claude-code-bin.nix { };
        pi-coding-agent = unstable.pi-coding-agent;
        prek = unstable.prek;
        uv = unstable.uv;
        yt-dlp = unstable.yt-dlp;
      } // nixpkgs.lib.optionalAttrs (system == darwinSystem) {
        # 26.11's llama-cpp 1.0.0 fails test-quant-type-selection on Apple silicon.
        whisper-cpp = unstable.whisper-cpp;
      };

    mkPkgs = system: import nixpkgs {
      inherit system;
      config = nixpkgsConfig;
      overlays = [ (mkOverlay system) ];
    };

    darwinPkgs = mkPkgs darwinSystem;
    linuxPkgs = mkPkgs linuxSystem;
    darwinOverlay = mkOverlay darwinSystem;

    # Per-host parameters; checkout paths follow from the workspace root.
    mkArgs = { username, homeDirectory, workDir }: {
      inherit username homeDirectory workDir;
      dotfilesDir = "${workDir}/personal/dotfiles";
      agentsDir = "${workDir}/personal/agents";
    };
    macArgs = mkArgs {
      username = "vkalyan";
      homeDirectory = "/Users/vkalyan";
      workDir = "/Users/vkalyan/workspace";
    };
    devPodArgs = mkArgs {
      username = "root";
      homeDirectory = "/root";
      workDir = "/workspace";
    };

    mkHome = { pkgs, args, hostModule }:
      home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = args;
        modules = [ ./home.nix hostModule ];
      };
  in {
    # Home Manager-only build for the Mac.
    homeConfigurations."cw" = mkHome {
      pkgs = darwinPkgs;
      args = macArgs;
      hostModule = ./mac.nix;
    };

    # Home Manager-only build for the dev pod.
    homeConfigurations."vivek-dev" = mkHome {
      pkgs = linuxPkgs;
      args = devPodArgs;
      hostModule = ./dev-pod.nix;
    };

    # nix-darwin system with Home Manager integrated
    darwinConfigurations."cw" = nix-darwin.lib.darwinSystem {
      system = darwinSystem;
      modules = [
        ./host.nix
        home-manager.darwinModules.home-manager
        {
          nixpkgs.config = nixpkgsConfig;
          nixpkgs.overlays = [ darwinOverlay ];
          home-manager.extraSpecialArgs = macArgs;
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.vkalyan.imports = [ ./home.nix ./mac.nix ];
        }
      ];
    };
  };
}
