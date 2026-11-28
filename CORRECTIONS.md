# Corrections apportées au dépôt (revue du 27/11/2026)

Problèmes constatés en testant le dépôt d'origine sur une machine neuve (GitHub Codespaces,
Docker 29, Containerlab 0.83), puis corrections appliquées.

| # | Problème constaté | Gravité | Correction |
|---|---|---|---|
| 1 | Trafic IPv4 bloqué entre les PC/serveurs et les routeurs (ping 100 % de perte, traceroute muet dès le 1er saut) : Docker met `FORWARD` en `policy DROP` et filtre le trafic des bridges Linux | Bloquant | Nouveau `setup_bridges.sh` qui crée les bridges **et** ajoute les règles `iptables -I FORWARD -i/-o sw-lan/sw-dmz -j ACCEPT` |
| 2 | `setup_bridges.sh` appelé dans le README mais absent du dépôt | Bloquant | Script ajouté (`up` / `down`) |
| 3 | DNS sans réponse : la zone était écrite avec `\$TTL 60` (le `\` reste dans le fichier à cause des guillemets), donc BIND ne chargeait pas la zone | Bloquant | `\$TTL` remplacé par `$TTL` dans `init_services.sh` + vérification `named-checkzone` |
| 4 | Dossier `clab-projet9/` versionné : généré automatiquement, il contient une clé privée TLS (`.tls/ca/ca.key`) et des clés SSH | Sécurité | Dossier retiré, ajout d'un `.gitignore` |
| 5 | `init_services.sh` appelait `~/Desktop/projet9/traffic_control.sh` (chemin propre à un seul PC) | Moyen | Chemin relatif au script (`$SCRIPT_DIR/traffic_control.sh`) |
| 6 | Le trafic de fond démarrait avant la convergence OSPF (≈ 40 s) | Moyen | `init_services.sh` attend que les voisins OSPF soient `Full` avant de lancer le trafic |
| 7 | Avertissements `Can't open /etc/frr/vtysh.conf` à chaque commande `vtysh` | Faible | Ajout de `configs/*/vtysh.conf` et montage dans `projet9.clab.yml` |
| 8 | Latence de 210–250 ms observée côté LAN : file d'attente `tc` trop longue (`latency 400ms`) | Faible | Réduit à `latency 50ms` (le débit reste limité à 100 Mbit/s) |
| 9 | URL de clonage cassée dans le README (`github.com//...`) | Faible | URL corrigée, guide de déploiement mis à jour |
| 10 | Pas de moyen rapide de vérifier le lab | Ajout | Nouveau `verify.sh` : 13 tests automatiques (OSPF, ping v4/v6, chemin, web, DNS, tc, trafic) |

Fichiers non modifiés : `traffic_control.sh`, `configs/*/frr.conf`, `configs/*/daemons`.

Point à vérifier par l'équipe : le titre du README mentionne « INSAT RT3 ».
