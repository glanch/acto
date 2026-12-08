# Replace <WAN_IFACE> with your real upstream interface (e.g. eth0 or wlan0)
WAN_IFACE=wlp14s0
LAN_IFACE=wlp20s0u3

# Enable IP forwarding
echo 1 > /proc/sys/net/ipv4/ip_forward

# Allow forwarding from LAN to WAN
iptables -A FORWARD -i $LAN_IFACE -o $WAN_IFACE -j ACCEPT
iptables -A FORWARD -i $WAN_IFACE -o $LAN_IFACE -m state --state RELATED,ESTABLISHED -j ACCEPT

# NAT (masquerade) traffic from LAN to WAN
iptables -t nat -A POSTROUTING -s 10.0.64.0/24 -o $WAN_IFACE -j MASQUERADE
