# gStone IP Widget
# Prints IPv4 address JSON, a divider, then one "iface kind" line for each
# wired, WiFi or Tailscale interface. Other interfaces are ignored.
# GSTONE_IP_WIDGET_DEMO=1 prints documentation-range addresses for screenshots.
# It stays off unless that variable is set.
if [ "${GSTONE_IP_WIDGET_DEMO:-}" = "1" ]; then
    printf '%s\n' '['
    printf '%s\n' '  {"ifname":"wlan0","addr_info":[{"family":"inet","scope":"global","local":"192.0.2.47"}]},'
    printf '%s\n' '  {"ifname":"tailscale0","addr_info":[{"family":"inet","scope":"global","local":"100.64.0.7"}]}'
    printf '%s\n' ']'
    printf '%s\n' '---GS---'
    printf '%s\n' 'wlan0 wifi'
    printf '%s\n' 'tailscale0 tailscale'
    exit 0
fi
ip -4 -j addr 2>/dev/null || printf '%s\n' '[]'
printf '\n---GS---\n'
for n in /sys/class/net/*; do
    [ -d "$n" ] || continue
    b=$(basename "$n")
    case "$b" in
        lo|docker*|veth*|br-*|br[0-9]*|virbr*|cni*|flannel*|podman*|zt*|nm-*|cali*|dummy*|bond*|vlan*|vnet*|vbox*|vmnet*|wg-*|sit|ip6tnl|ifb|gre|gretap|tun|tap|kube*|pod*|macvlan*|ipvlan*|vcan*|vir*)
            continue
            ;;
    esac
    kind=
    case "$b" in
        tailscale*) kind=tailscale ;;
    esac
    if [ -z "$kind" ]; then
        if [ -d "$n/wireless" ] || [ -d "$n/phy80211" ]; then
            kind=wifi
        fi
    fi
    if [ -z "$kind" ]; then
        case "$b" in
            wl*) kind=wifi ;;
            en*|eth*|em*) kind=wired ;;
        esac
    fi
    if [ -z "$kind" ] && [ -e "$n/device" ]; then
        kind=wired
    fi
    if [ -n "$kind" ]; then
        printf '%s %s\n' "$b" "$kind"
    fi
done
