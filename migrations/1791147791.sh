echo "Answer ARP only for each interface's own address, so a dock and Wi-Fi on one network keep their routes"

# Boot applies the shipped file regardless; this applies it now. The kernel
# uses the higher of the "all" value and an interface's own, so "all" covers
# the interfaces that already exist.
sysctl_conf="${MAITRI_ARP_SYSCTL_CONF:-/etc/sysctl.d/90-maitri-arp.conf}"

if [[ $(sysctl -n net.ipv4.conf.all.arp_ignore) == "1" && $(sysctl -n net.ipv4.conf.all.arp_announce) == "2" ]]; then
  exit 0
fi

sudo sysctl -p "$sysctl_conf" >/dev/null || maitri-state set reboot-required
