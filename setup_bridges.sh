#!/bin/bash
# Crée les commutateurs virtuels SW-LAN et SW-DMZ (bridges Linux) sur la machine hôte
# et autorise le trafic qui les traverse.
#
# Pourquoi les règles iptables ? Docker charge le module br_netfilter et met la chaîne
# FORWARD en "policy DROP" : sans ces règles, tout le trafic IPv4 qui traverse un bridge
# (PC -> R-LAN, R-DMZ -> serveurs) est silencieusement bloqué.
#
# Usage : sudo ./setup_bridges.sh        (création)
#         sudo ./setup_bridges.sh down   (suppression)

set -e

if [ "$(id -u)" -ne 0 ]; then
  echo "Ce script doit être lancé avec sudo : sudo ./setup_bridges.sh"
  exit 1
fi

BRIDGES="sw-lan sw-dmz"

add_rule() {   # $1 = iptables ou ip6tables, $2 = -i/-o, $3 = bridge
  command -v "$1" >/dev/null 2>&1 || return 0
  "$1" -C FORWARD "$2" "$3" -j ACCEPT 2>/dev/null || "$1" -I FORWARD "$2" "$3" -j ACCEPT
}

del_rule() {
  command -v "$1" >/dev/null 2>&1 || return 0
  while "$1" -C FORWARD "$2" "$3" -j ACCEPT 2>/dev/null; do
    "$1" -D FORWARD "$2" "$3" -j ACCEPT
  done
}

case "${1:-up}" in
  up)
    for br in $BRIDGES; do
      ip link show "$br" >/dev/null 2>&1 || ip link add "$br" type bridge
      ip link set "$br" up
      for fw in iptables ip6tables; do
        add_rule "$fw" -i "$br"
        add_rule "$fw" -o "$br"
      done
      echo "Bridge $br prêt (trafic autorisé dans FORWARD)."
    done
    ;;
  down)
    for br in $BRIDGES; do
      for fw in iptables ip6tables; do
        del_rule "$fw" -i "$br"
        del_rule "$fw" -o "$br"
      done
      ip link show "$br" >/dev/null 2>&1 && ip link del "$br"
      echo "Bridge $br supprimé."
    done
    ;;
  *)
    echo "Usage : sudo $0 {up|down}"
    exit 1
    ;;
esac
