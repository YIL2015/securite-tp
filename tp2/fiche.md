# TP2 — Fiche de surface d'attaque ACME — Paule
Matricule : HE134869

## Carte des cibles (7)
| IP | Port / proto | Service | Produit / version | Rôle supposé / notes |
|----|--------------|---------|-------------------|----------------------|
| 172.21.0.10 | 80/tcp | http | Apache httpd 2.4.69 (Unix) | serveur web ; méthode TRACE activée (risque) |
| 172.21.0.11 | 22/tcp | ssh | OpenSSH 8.9p1 Ubuntu | serveur SSH |
| 172.21.0.13 | 6379/tcp | redis | Redis 7.4.11 | base clé-valeur ; ACCÈS SANS AUTHENTIFICATION, bind * |
| 172.21.0.14 | aucun port trouvé (top-1000 TCP) | non identifié | — | discrète ; non testé : tous les ports TCP + UDP |
| 172.22.0.12 | 3306/tcp | mysql | MySQL 8.0.43 | base de données |
| 172.22.0.13 | 139,445/tcp | smb | Samba smbd 4 | partage de fichiers ; partages public + staff |
| 172.22.0.14 | 161/udp | snmp | SNMPv2c (community "public") ; Cisco IOS 15.7(3)M3 | routeur de bordure (enum-edge-router-01, HQ Datacenter Rack 12) |

Note : les adresses .1 (172.21.0.1 / 172.22.0.1) sont les passerelles de Kali, pas des cibles.
Limite du scan : "hôte vivant" sans port TCP ouvert ne veut pas dire "sans service" — le scan par défaut ne teste que ~1000 ports TCP, ni tous les ports, ni l'UDP (Redis 6379 et SNMP 161/udp n'apparaissaient qu'avec un scan ciblé).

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

## Captures d'écran (mission 2)

**2a — SMB en invité** (`smbclient -U '%' -N`) : partages public, staff et IPC$ listés ; `policy.txt` lisible en invité révèle le compte de sauvegarde `adminservice` ; `staff` refusé (NT_STATUS_ACCESS_DENIED), refus attendu.
![SMB invité](captures/2a-smb-invite-public-staff.png)

**2b — MySQL avec le compte root fourni** : bases présentes, dont `employees`.
![MySQL show databases](captures/2b-mysql-show-databases.png)

**2b — Tables sensibles** : `system_config` contient backup_user / backup_pw en clair ; `salaries` contient salaires et comptes bancaires (données métier sensibles).
![MySQL system_config et salaries](captures/2b-mysql-system-config-salaries.png)

**2b — Table `employees`** : on y retrouve `adminservice` (Backup Service Account), le même compte que dans policy.txt.
![MySQL employees](captures/2b-mysql-employees.png)

**2c — SNMP** (`snmpwalk -v2c -c public`) : modèle Cisco IOS 15.7(3)M3, contact noc@enum.lab, nom enum-edge-router-01, emplacement HQ Datacenter - Rack 12.
![snmpwalk system](captures/2c-snmpwalk-system.png)

## Captures d'écran (mission 3)

**3 — Identifier puis tester** : `searchsploit apache 2.4.49` liste « Apache HTTP Server 2.4.49 - Path Traversal & Remote Code Execution (RCE) ». La requête ordinaire `/etc/passwd` renvoie 404, alors que la requête encodée `/icons/.%2e/.%2e/.%2e/.%2e/etc/passwd` (avec `--path-as-is`) renvoie le contenu de /etc/passwd du conteneur : le path traversal est confirmé (lecture de fichier, pas un shell).
![searchsploit et path traversal](captures/3-searchsploit-path-traversal.png)

## Constats expliqués

### Constat 1 — Redis exposé sans authentification
- Preuve : `nmap -p6379 --script redis-info 172.21.0.13` renvoie version, OS, mémoire, rôle (master), adresses d'écoute — sans aucun identifiant.
- Condition d'accès : AUCUNE authentification ; Redis écoute sur toutes les interfaces (bind *) → accessible depuis tout le segment 172.21.0.0/24.
- Risque : n'importe quelle machine du réseau peut lire/écrire les données Redis (et potentiellement pivoter).
- Recommandation : activer un mot de passe (requirepass), restreindre l'écoute à 127.0.0.1, filtrer le port 6379. Vérification : relancer redis-info → accès refusé, tout en laissant l'application légitime se connecter.

### Constat 2 — Secret de sauvegarde stocké en clair (SMB + MySQL)
- Preuve : le partage SMB public (policy.txt) + le roster (compte jdoe) nomment le compte `adminservice` ; `SELECT * FROM system_config;` (MySQL, root fourni) affiche backup_user=adminservice et backup_pw=BaK-2024-c0ld! en clair.
- Condition d'accès : nom du compte lisible en INVITÉ (SMB public) ; mot de passe lisible avec un COMPTE ADMIN fourni (root MySQL).
- Risque : réutilisation d'identifiants — ce mot de passe pourrait ouvrir d'autres services. PROUVÉ : le secret est lisible. PAS PROUVÉ : qu'il fonctionne ailleurs (non testé).
- Recommandation : ne jamais stocker de mot de passe en clair dans une base ; retirer la ligne de system_config, faire une rotation du mot de passe adminservice, restreindre l'accès à la table. Vérification : relire system_config → plus aucun secret ; vérifier que la sauvegarde légitime fonctionne toujours.

### Constat 3 — SNMP : community triviale et en clair
- Preuve : `snmpwalk -v2c -c public 172.22.0.14 1.3.6.1.2.1.1` renvoie modèle (Cisco IOS 15.7(3)M3), nom, contact, emplacement physique. Capture tshark : la community "public" apparaît en clair dans chaque paquet.
- Condition d'accès : secret partagé TRIVIAL (community "public" = valeur par défaut) ; de plus non chiffré (SNMPv2c).
- Risque : profil complet de l'équipement (version → CVE, emplacement physique → attaque physique/prétexte) ; la community se capture par simple écoute.
- Recommandation : passer à SNMPv3 (authentification + chiffrement) OU au minimum changer la community et filtrer l'accès SNMP (ACL/pare-feu). Un secret plus long NE corrige PAS l'absence de chiffrement.

## Mission 2d — Trace réseau (PCAP)
- Observateur sans avoir vu mon terminal : il voit qui parle à qui (172.22.0.1 ↔ 172.22.0.14), que c'est du SNMP, et la community "public" en clair — réutilisable.
- Community lisible : oui, "public" visible dans chaque paquet (tshark -e snmp.community).
- Un secret plus long suffirait-il ? Non : il voyagerait quand même en clair. Le problème est l'absence de chiffrement → solution SNMPv3.
- Voir le trafic ne prouve PAS qu'un IDS a déclenché une alerte (observer ≠ détecter).

## Mission 3 — Une version, une CVE, une preuve (CVE-2021-41773)
- Bannière du serveur : Apache httpd 2.4.49 (curl -I sur 127.0.0.1:8080).
- CVE associée : CVE-2021-41773 (path traversal), trouvée via searchsploit apache 2.4.49.
- Conditions : la version 2.4.49 NE suffit PAS seule — il faut aussi une config vulnérable (répertoire non restreint type /icons/, pas en "require all denied"). Version + configuration.
- Preuve du test : `curl --path-as-is 'http://127.0.0.1:8080/icons/.%2e/.%2e/.%2e/.%2e/etc/passwd'` renvoie le contenu de /etc/passwd ; une requête normale /etc/passwd renvoie 404. Le %2e est un point ENCODÉ qui contourne le filtre bloquant les ".." en clair (lien TP1 : encoder n'est pas chiffrer ni sécuriser).
- Impact réellement obtenu : LECTURE d'un fichier système (liste des comptes). PAS les mots de passe (hashés dans /etc/shadow), PAS un shell / contrôle du système.
- Correction recommandée : mettre à jour Apache vers 2.4.51+ (la 2.4.50 ne corrigeait que partiellement) et mettre "require all denied" sur les répertoires hors du dossier web.

## Mission 4 (optionnelle) — D'un vieux service à un shell
- Service + version : (non réalisée)
- Ce que l'accès permet :
- Différence avec la lecture de fichier de la M3 :
- Protection qui empêcherait l'exploitation :

## Conclusion
- À corriger en premier : le serveur Apache vulnérable (CVE-2021-41773) — vulnérabilité PUBLIQUE, exploit connu, potentiellement une exécution de code à distance (RCE) si mod_cgi est actif ; un simple patch (2.4.51+) ferme un trou CONFIRMÉ. Dans la foulée, fermer Redis (accès réseau sans authentification, porte grande ouverte).
- Comment vérifier sans casser les usages utiles : rejouer le test path traversal → doit renvoyer 404, et vérifier que les pages légitimes s'affichent toujours ; pour Redis, relancer redis-info → doit être refusé, en confirmant que l'application légitime se connecte encore.
