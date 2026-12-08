{ config, lib, pkgs, ... }:
let
  interface = "wlp20s0u3";
  ssid = "MyHotspot";
  password = "MySecretPassword";
  mac = "9A:4F:C3:27:89:1D";

in
{
  imports = [
    ./tailscale.nix
    ./netbird.nix
    ./extra-hosts.nix
  ];

  # systemd.network.networks."10-wifi" = {
  #   matchConfig.Name = "wlp20s0u3";
  #   address = [ "10.0.64.1/24" ];
  #   # Remove or change gateway if this machine is meant to act as a router
  #   # gateway = [ "10.0.64.254" ]; 
  #   dns = [ "1.1.1.1" "8.8.8.8" ];
  # };

  # networking.interfaces.${interface}.ipv4.addresses = [
  #   {
  #     address = "10.0.64.1";
  #     prefixLength = 24;
  #   }
  # ];
  # Create an access point
  # services.hostapd.enable = true;
  # services.hostapd.radios.${interface} = {
  #   wifi4.enable = false;
  #   wifi5.enable = false;
  #   #settings.ieee80211n = true; # otherwise enabled by wifi4.enable
  #   #    wifi4.enable = true;
  #   #wifi5.enable = false;
  #   #band = "2g"; # Equivalent to hw_mode=g
  #   #channel = 1;
  #   countryCode = "DE";
  #   driver = "nl80211";

  #   channel=6;
  #   #wifi4.capabilities = [
  #   #  "HT20"
  #   #  "SHORT-GI-20"
  #   #  "DSSS_CCK-40"
  #   #];

  #   networks.${interface} = {
  #     ssid = "TestRouter";
  #     authentication = {
  #       mode = "wpa2-sha256";
  #       wpaPassword = "testtest";
  #     };
  #   };
  # };

  # # # Updated dnsmasq config using `settings`
  # services.dnsmasq = {
  #   enable = true;
  #   resolveLocalQueries = false;
  #   settings = {
  #     interface = interface;
  #     bind-interfaces = true;
  #     domain-needed = true;
  #     bogus-priv = true;
  #     dhcp-range = "10.0.64.10,10.0.64.100,12h";
  #     no-dhcp-interface = "eth0";
  #     dhcp-option = [
  #       "3,10.0.64.1" # gateway
  #       "6,10.0.64.1" # DNS
  #     ];
  #   };
  # };
  
  # # Allow DNS, DHCP in firewall
  # networking.firewall.allowedUDPPorts = [ 53 67 68 ];
  # networking.firewall.allowedTCPPorts = [ 53 ];

  # # Enable kernel IP forwarding
  # boot.kernel.sysctl."net.ipv4.ip_forward" = true;

  ## Networking

  # Set Hostname
  networking.hostName = "acto";

  # WiFi by NetworkManager

  networking.networkmanager.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;
  systemd.network.wait-online.enable = false;
  # Instead, use systemd networking

  networking.useNetworkd = true;
  systemd.network.enable = true;

  systemd.network.networks."10-ignore-wifi" = {
    matchConfig = {
      Name = "wlp14s0";
    };
    networkConfig = {
      DHCP = "no";
      IgnoreCarrierLoss = "true";
      ConfigureWithoutCarrier = "yes";
    };
    linkConfig = {
      Unmanaged = "yes";
    };
  };

  systemd.network.networks."10-ignore-eth" = {
    matchConfig = {
      Name = "enp7s0";
    };
    networkConfig = {
      DHCP = "yes";
      IgnoreCarrierLoss = "true";
      ConfigureWithoutCarrier = "yes";
    };
    linkConfig = {
      Unmanaged = "yes";
    };
  };

  systemd.services."systemd-networkd".environment.SYSTEMD_LOG_LEVEL = "debug";

  # Enable DHCP on ethernet port
  networking.interfaces.enp7s0.useDHCP = lib.mkDefault true;

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  services.openssh.settings.PermitRootLogin = "yes";

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  users.users.christopher = {
    extraGroups = [ "networkmanager" ];
  };

  custom.networking.tailscale.enable = true;
  custom.networking.netbird.enable = true;
}
