{
  # nixpkgs
  nixConfig = {
    extra-substituters = [
      "https://colmena.cachix.org"
      "https://hyprland.cachix.org"
      "https://ai.cachix.org"
      "https://nix-community.cachix.org"
      "https://cache.nixos-cuda.org"
    ];
  };
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  inputs.nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
  # Patches
  inputs.nixpkgs-patcher.url = "github:gepbird/nixpkgs-patcher";
  # inputs.nixpkgs-patch-git-review-bump = {
  #     url = "https://github.com/NixOS/nixpkgs/pull/554047.diff";
  #     flake = false;
  #   };
  # Fractional Scaling Fixes for Moonlight / Looking Glass Client
  inputs.nixpkgs-moonlightlookingglassfix.url = "github:glanch/nixpkgs/moonshine-looking-glass";

  # Hyprlandg
  inputs.hyprland = {
    url = "github:hyprwm/Hyprland";
    #inputs.nixpkgs.follows = "nixpkgs";
  };

  # Home Manager
  inputs.home-manager = {
    url = "github:nix-community/home-manager/release-26.11";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # VSCode extensions
  inputs.nix-vscode-extensions = {
    url = "github:nix-community/nix-vscode-extensions";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # NUR
  inputs.nur.url = "github:nix-community/NUR";

  # Specialized NUR part as input for firefox addons
  inputs.firefox-addons = {
    url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Virtualisation with VFIO
  inputs.nixos-vfio.url = "github:glanch/nixos-vfio/additional_device_xml";

  # microvm.nix
  # Fork containing option for disabling PCI device unbinding
  inputs.microvm.url = "github:glanch/microvm.nix/option_unbind_pci_devices";
  inputs.microvm.inputs.nixpkgs.follows = "nixpkgs";

  # Tools
  inputs.deploy-rs.url = "github:serokell/deploy-rs";
  inputs.agenix.url = "github:ryantm/agenix";
  inputs.disko.url = "github:nix-community/disko";


  inputs.nix-colors.url = "github:misterio77/nix-colors";

  # Music Production Enhancement
  inputs.musnix.url = "github:musnix/musnix";
  
  # Custom dmenu
  inputs.walker.url = "github:abenz1267/walker";

  # Sandboxed Claude dev shells
  inputs.agent-sandbox-kit.url = "git+ssh://git@github.com/glanch/agent-sandbox-kit?rev=920fc2e8fbed4300c5ed8162becda70c327d7b8a";
  inputs.agent-sandbox-kit.inputs.nixpkgs.follows = "nixpkgs";

  outputs =
    { self, nixpkgs, nixpkgs-patcher, home-manager, deploy-rs, agenix, disko, hyprland, nix-vscode-extensions, nur, firefox-addons, nixos-vfio, nixpkgs-unstable, microvm, nix-colors, musnix, walker, agent-sandbox-kit, ... }@attrs:

    let
      system = "x86_64-linux";
      sandboxPkgs = import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [ "claude-code" ];
      };
      sandboxShells = agent-sandbox-kit.lib.${system}.mkAgentSandboxShells {
        pkgs = sandboxPkgs;
        packages = with sandboxPkgs; [ git ripgrep fd jq nixpkgs-fmt ];
        env = { };
        domains = {
          "anthropic.com" = "*";
          "claude.com" = "*";
          "github.com" = [ "GET" "HEAD" ];
          "githubusercontent.com" = [ "GET" "HEAD" ];
          "nixos.org" = [ "GET" "HEAD" ];
        };
      };
    in
    {
      devShells.${system}.claudesbxed = sandboxShells.shell;

      nixosConfigurations."acto" = nixpkgs-patcher.lib.nixosSystem {
        system = system;
        specialArgs = attrs;
        modules = [ ./configuration.nix ];
      };

      deploy.nodes.acto = {
        hostname = "acto.fritz.box";
        fastConnection = true;
        profiles = {
          system = {
            sshUser = "root";
            path =
              deploy-rs.lib.x86_64-linux.activate.nixos self.nixosConfigurations."acto";
            user = "root";
          };
        };
      };

      checks = builtins.mapAttrs (system: deployLib: deployLib.deployChecks self.deploy) deploy-rs.lib;
    };
}
