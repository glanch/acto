{ config, pkgs,  ...}:
{
  services.ollama = {
    enable = false;
    # acceleration = "rocm";
  };
  services.open-webui.enable = true;
}