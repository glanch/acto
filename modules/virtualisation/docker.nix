{ lib, config, pkgs, ... }:
with lib;
let
  cfg = config.custom.virtualisation.docker;
in
{
  imports = [ ];
  options.custom.virtualisation.docker = {
    enable = mkEnableOption "Enable Docker";
  };

  config = mkIf cfg.enable
    {
      virtualisation = {
        docker.enable = true;
        containers.registries.settings.unqualified-search-registries = [ "docker.io" ];
        podman = {
          enable = true;
          dockerCompat = false;
          defaultNetwork.settings.dns_enabled = true; # Required for containers under podman-compose to be able to talk to each other.
        };
      };
    };
}

