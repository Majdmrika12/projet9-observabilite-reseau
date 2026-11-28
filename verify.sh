#!/bin/bash
# Vérifie automatiquement que le laboratoire fonctionne (à lancer après init_services.sh).
# Usage : ./verify.sh     (ajouter sudo si votre utilisateur n'est pas dans le groupe docker)

PASS=0; FAIL=0
check() {   # $1 = description, $2 = commande, $3 = motif attendu dans la sortie
  out=$(timeout 20 bash -c "$2" 2>/dev/null)
  if echo "$out" | grep -qE "$3"; then
    echo "[OK]    $1"; PASS=$((PASS+1))
  else
    echo "[ECHEC] $1"; FAIL=$((FAIL+1))
  fi
}

X="docker exec"
check "OSPFv2 : 2 voisins Full sur R-CORE" "$X clab-projet9-r-core vtysh -c 'show ip ospf neighbor' | grep -c Full" "^2$"
check "OSPFv3 : 2 voisins Full sur R-CORE" "$X clab-projet9-r-core vtysh -c 'show ipv6 ospf6 neighbor' | grep -c Full" "^2$"
check "R-LAN connaît la DMZ (10.10.3.0/24)" "$X clab-projet9-r-lan vtysh -c 'show ip route ospf'" "10\.10\.3\.0/24"
check "Ping IPv4 PC1 -> SRV-WEB" "$X clab-projet9-pc1 ping -c2 -W2 10.10.3.10" " 0% packet loss"
check "Ping IPv6 PC1 -> SRV-WEB" "$X clab-projet9-pc1 ping -c2 -W2 2001:db8:10:3::10" " 0% packet loss"
check "Ping IPv4 ATTACKER -> SRV-WEB" "$X clab-projet9-attacker ping -c2 -W2 10.10.3.10" " 0% packet loss"
check "Chemin LAN -> DMZ par le lien L23" "$X clab-projet9-pc1 traceroute -n -m 5 -w 2 10.10.3.10" "10\.0\.23\.2"
check "Web IPv4 (HTTP 200)" "$X clab-projet9-pc1 curl -s --max-time 5 -o /dev/null -w '%{http_code}' http://10.10.3.10/index.html" "^200$"
check "Web IPv6 (HTTP 200)" "$X clab-projet9-pc1 curl -s --max-time 5 -o /dev/null -w '%{http_code}' 'http://[2001:db8:10:3::10]/index.html'" "^200$"
check "DNS A srv-web.entreprise.local" "$X clab-projet9-pc1 dig +time=2 +tries=1 @10.10.3.53 srv-web.entreprise.local A +short" "^10\.10\.3\.10$"
check "DNS AAAA via IPv6" "$X clab-projet9-pc2 dig +time=2 +tries=1 @2001:db8:10:3::53 srv-web.entreprise.local AAAA +short" "2001:db8:10:3::10"
check "Limite 100 Mbit/s sur R-CORE eth1" "$X clab-projet9-r-core tc qdisc show dev eth1" "rate 100Mbit"
check "Trafic de fond actif sur PC1" "$X clab-projet9-pc1 pgrep -f bg_traffic.sh" "[0-9]"

echo
echo "Résultat : $PASS OK, $FAIL échec(s)"
[ "$FAIL" -eq 0 ]
