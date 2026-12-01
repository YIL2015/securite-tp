# TP2 — Fiche de surface d'attaque ACME — Paule
Matricule : _______________

## Carte des cibles (7)
| IP | Port / proto | Service | Produit / version | Rôle supposé / notes |
|----|--------------|---------|-------------------|----------------------|
| 172.21.0.10 | 80/tcp | http | Apache httpd 2.4.69 (Unix) | serveur web ; méthode TRACE activée (risque) |
| 172.21.0.11 | 22/tcp | ssh | OpenSSH 8.9p1 Ubuntu | serveur SSH |
| 172.21.0.13 | 6379/tcp | redis | Redis 7.4.11 | base clé-valeur ; ACCÈS SANS AUTHENTIFICATION, bind * |
| 172.21.0.14 | aucun port trouvé (top-1000 TCP) | non identifié | — | discrète ; non testé : tous les ports TCP + UDP |
| 172.22.0.12 | 3306/tcp | mysql | MySQL 8.0.43 | base de données |
| 172.22.0.13 | 139,445/tcp | smb | Samba smbd 4 | partage de fichiers (SMB) |
| 172.22.0.14 | 161/udp | snmp | SNMPv1/v3, community "public" | équipement réseau (hostname enum-edge-router-01) |

Note : les adresses .1 (172.21.0.1 / 172.22.0.1) sont les passerelles de Kali, pas des cibles.
Limite du scan : "hôte vivant" sans port ouvert ne veut pas dire "sans service" — le scan par défaut ne teste que ~1000 ports TCP, ni tous les ports, ni l'UDP (Redis 6379 et SNMP 161/udp n'apparaissaient qu'avec un scan ciblé).

## Captures d'écran (mission 1)

**1a — Host discovery** (`sudo nmap -sn` sur les deux segments) : 4 hôtes + passerelle .1 sur 172.21.0.0/24, 3 hôtes + .1 sur 172.22.0.0/24.
![Host discovery](captures/1a-host-discovery.png)

**1b — Scan de services** (`nmap -sV`) : Apache 2.4.69 sur .10, OpenSSH 8.9p1 sur .11 ; .13 n'affiche aucun port ouvert dans les 1000 ports par défaut.
![Scan -sV DMZ et LAN](captures/1b-scan-sV-dmz-lan.png)

**1b — Scans ciblés** : Redis 7.4.11 apparaît sur 172.21.0.13:6379 ; SNMP (161/udp, community public) sur 172.22.0.14, hôte enum-edge-router-01.
![Scan Redis et SNMP UDP](captures/1b-scan-redis-snmp-udp.png)

**1d — Scripts NSE par défaut** (`nmap -sC`) : méthode HTTP TRACE signalée sur .10, clés d'hôte SSH sur .11.
![NSE -sC](captures/1d-nse-sC-web-ssh.png)

**1d — `redis-info`** : version, OS, rôle master, écoute sur toutes les interfaces (`*`), obtenus sans identifiant.
![NSE redis-info](captures/1d-nse-redis-info.png)

## Constats expliqués (au moins 2)

### Constat 1 — Redis exposé sans authentification
- Preuve : `nmap -p6379 --script redis-info 172.21.0.13` renvoie version, OS, mémoire, rôle (master), adresses d'écoute — sans aucun identifiant.
- Condition d'accès : AUCUNE authentification ; Redis écoute sur toutes les interfaces (bind *), donc accessible depuis tout le segment 172.21.0.0/24.
- Risque : n'importe quelle machine du réseau peut lire et écrire les données Redis (et potentiellement pivoter plus loin).
- Recommandation : activer un mot de passe (requirepass), restreindre l'écoute à 127.0.0.1, filtrer le port 6379 au niveau réseau. Vérification : relancer redis-info → l'accès doit être refusé, tout en laissant l'application légitime se connecter.

### Constat 2 — (à compléter en Mission 2)
- Preuve :
- Condition d'accès :
- Risque :
- Recommandation :

## Mission 2d — Trace réseau (PCAP)
- Ce qu'un observateur apprend sans avoir vu mon terminal :
- La community SNMP lisible en clair :
- Un secret plus long corrigerait-il l'absence de chiffrement ? :

## Mission 3 — Une version, une CVE, une preuve
- Bannière du serveur :
- CVE associée :
- Conditions (config requise, pas juste la version) :
- Preuve du test (requête + code de réponse) :
- Impact réellement obtenu :
- Correction recommandée :

## Mission 4 (optionnelle) — D'un vieux service à un shell
- Service + version :
- Ce que l'accès permet :
- Différence avec la lecture de fichier de la M3 :
- Protection qui empêcherait l'exploitation :

## Conclusion
- À corriger en premier (et pourquoi) :
- Comment vérifier ce choix sans casser les usages utiles :
