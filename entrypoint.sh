#!/bin/sh

set -euo pipefail

add_rule() {
  table=$1
  shift
  if ! iptables -t "$table" -C "$@" >/dev/null 2>&1; then
    iptables -t "$table" -A "$@"
  fi
}

# mark 1 -> loopback -> TPROXY with original dst preserved
ip rule add fwmark 1 lookup 100 2>/dev/null || true
ip route add local 0.0.0.0/0 dev lo table 100 2>/dev/null || true

# xray owns mark 255 - skip
add_rule mangle OUTPUT -m mark --mark 255 -j RETURN

# loopback - skip
add_rule mangle OUTPUT -o lo -j RETURN

# RFC1918 - skip
add_rule mangle OUTPUT -d 10.0.0.0/8 -j RETURN
add_rule mangle OUTPUT -d 172.16.0.0/12 -j RETURN
add_rule mangle OUTPUT -d 192.168.0.0/16 -j RETURN

# mark all internet traffic
add_rule mangle OUTPUT -j MARK --set-mark 1

# preroute TPROXY marked packets to Xray on port 12345
add_rule mangle PREROUTING -m mark --mark 1 -p tcp -j TPROXY --tproxy-mark 1 --on-port 12345
add_rule mangle PREROUTING -m mark --mark 1 -p udp -j TPROXY --tproxy-mark 1 --on-port 12345

exec "$@"
