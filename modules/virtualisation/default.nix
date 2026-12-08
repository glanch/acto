{ ... }:
{
  imports = [ ./docker.nix ./vfio.nix ./shmem.nix ];
  services.udev.extraRules = ''SUBSYSTEM=="usb", ATTR{idVendor}=="0403", ATTR{idProduct}=="6010", ATTR{serial}=="FactoryAIOT Pro", GROUP="kvm", MODE="0660"'';
  virtualisation.spiceUSBRedirection.enable = true;
  networking.firewall.checkReversePath = false;
}