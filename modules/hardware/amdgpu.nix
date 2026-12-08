{ config, lib, pkgs, ... }:

{
  boot.kernelModules = [ "amdgpu" ];
  # Enable PP_OVERDRIVE_MASK and all other flags that were set when writing this configuration
  # Checked with `cat /sys/module/amdgpu/parameters/ppfeaturemask`
  boot.kernelParams = [ "amdgpu.ppfeaturemask=0xfff7ffff" ];

  # Enable OpenGL
  hardware.graphics = {
    enable = true;
    # Not needed from 25.11
    #extraPackages = [ pkgs.amdvlk ];
    #extraPackages32 = [ pkgs.driversi686Linux.amdvlk ];
  };
}
