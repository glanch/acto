{ microvm, ... }:
{
  imports = [ microvm.nixosModules.host ./fancontrol-microvm.nix ./localllm-microvm.nix ];
  networking.nat = {
    enableIPv6 = true;
    enable = true;
    internalIPs = [ "10.0.0.0/24" ];
    # Change this to the interface with upstream Internet access
    externalInterface = "wlp14s0";
    #internalInterfaces = [ "vm2" ];

  };
}
