# TP3 — Attaques réseau : ARP, DNS, TCP — Paule
Matricule : HE134869

> Pour chaque exercice : ce que j'ai **fait**, ce que j'ai **observé**, ce que j'ai **compris**, avec les captures des moments clés.

## Exercice 1 — ARP cache poisoning, puis MITM (T1557.002, T1040)

Labo SEED — ARP Cache Poisoning Attack Lab.

### Environnement
3 conteneurs Docker sur le réseau local 10.9.0.0/24 :
- Hôte A (victime)   : IP 10.9.0.5     MAC 22:77:ab:67:f1:a8
- Hôte B (victime)   : IP 10.9.0.6     MAC 32:e2:65:d4:30:f6
- Hôte M (attaquant) : IP 10.9.0.105   MAC 2a:e7:ed:58:2b:17

Cadre : tout se fait en local dans la VM, sur le réseau Docker isolé du labo. Aucune action hors de cet environnement.

### Task 1 — Empoisonnement du cache ARP

**Fait**
Objectif : faire croire à A que l'IP de B (10.9.0.6) correspond à la MAC de l'attaquant M. Ainsi, le trafic que A envoie vers B part en réalité chez M.
Méthode : fabrication de paquets ARP avec Scapy, lancés depuis M, puis vérification du cache de A avec `arp -n`. Vérification systématique AVANT / APRÈS, cache remis à zéro entre chaque test avec `arp -d 10.9.0.6`.

**Observé**

*Variante 1.A — fausse REQUÊTE ARP (op=1)* — `docker exec M-10.9.0.105 python3 /volumes/task1a.py`
- AVANT : 10.9.0.6 → 32:e2:65:d4:30:f6 (vraie MAC de B)
- APRÈS : 10.9.0.6 → 2a:e7:ed:58:2b:17 (MAC de M)
- => l'attaque **FONCTIONNE**.

*Variante 1.B — fausse RÉPONSE ARP (op=2)*
- Scénario 1 (entrée de B déjà présente) : APRÈS : 10.9.0.6 → 32:e2:65:d4:30:f6 (inchangé) => **ÉCHEC**, la réponse non sollicitée est ignorée.
- Scénario 2 (entrée de B absente) : APRÈS : aucune entrée pour 10.9.0.6 => **ÉCHEC**, aucune entrée créée.

*Variante 1.C — ARP gratuit (gratuitous)*
- Scénario 1 (entrée de B déjà présente) : AVANT 10.9.0.6 → 32:e2:65:d4:30:f6 ; APRÈS 10.9.0.6 → 2a:e7:ed:58:2b:17 => **FONCTIONNE**, l'entrée existante est mise à jour.
- Scénario 2 (entrée de B absente) : [À COMPLÉTER avec ma dernière capture — entrée créée ou non]

**Tableau récapitulatif**

| Variante | Entrée déjà présente | Pas d'entrée |
|---|---|---|
| Requête (1.A) | OK (empoisonne) | OK (crée l'entrée) |
| Réponse (1.B) | ÉCHEC (ignorée) | ÉCHEC (ignorée) |
| ARP gratuit (1.C) | OK (met à jour) | [à confirmer] |

**Compris**
- ARP n'implémente AUCUNE sécurité : une machine croit la correspondance IP → MAC qu'on lui annonce, sans la vérifier.
- Les trois variantes ne se valent pas :
  - une REQUÊTE forgée est toujours acceptée : la machine retient l'expéditeur, comme pour du trafic normal ;
  - une RÉPONSE non sollicitée est ignorée par un Linux récent (paramètre noyau `arp_accept = 0`) ;
  - un ARP GRATUIT peut mettre à jour une entrée existante, mais (en général) n'en crée pas une nouvelle.
- => *Pourquoi une requête et une réponse n'ont pas le même effet* : la requête est traitée comme attendue, la réponse non sollicitée est traitée avec méfiance.
- Conséquence : une fois le cache empoisonné, A envoie vers M ce qu'elle croit envoyer à B. C'est la base d'une attaque de l'homme du milieu (MITM).
- Pilier CIA menacé : la CONFIDENTIALITÉ (lecture du trafic), et l'INTÉGRITÉ si l'attaquant modifie les paquets au passage.

**Défenses**
- Entrées ARP STATIQUES pour les hôtes critiques (ne peuvent plus être écrasées par une annonce forgée).
- Surveillance ARP (ex. arpwatch) ou Dynamic ARP Inspection (DAI) sur les switches manageables.
- CHIFFRER les communications (ex. SSH au lieu de Telnet) : même placé au milieu, l'attaquant ne lit rien d'exploitable.

### Task 2 — MITM sur Telnet

**Fait**
Empoisonnement SIMULTANÉ des caches de A et de B (A croit joindre B via la MAC de M, et B croit joindre A de même), puis activation du relais (IP forwarding) sur M pour que le trafic continue de circuler sans coupure. Session Telnet ouverte de A vers B, capturée à la volée avec Wireshark sur M.

**Observé**
Dans le flux TCP reconstitué (Follow TCP Stream), on lit en clair l'identifiant `seed`, puis `Password:` suivi de `dees`, et enfin l'invite `seed@...:~$` : la connexion a réussi et M a tout vu passer. (Les lettres de l'identifiant apparaissent doublées à cause de l'écho Telnet, mais restent parfaitement lisibles.)

**Compris**
- Telnet transporte tout en clair : une fois placé au milieu par l'empoisonnement ARP, l'attaquant récupère les identifiants sans aucun effort supplémentaire.
- C'est la démonstration concrète de la défense « chiffrer » de la Task 1 : avec SSH à la place de Telnet, M verrait passer des octets chiffrés inexploitables, même en restant au milieu.
- Piliers CIA menacés : CONFIDENTIALITÉ (lecture des identifiants) et INTÉGRITÉ (M pourrait modifier les données relayées).

### Captures

**Environnement — `ip addr` des 3 conteneurs** : confirme les IP et MAC relevées (A 10.9.0.5 / 22:77:ab:67:f1:a8, B 10.9.0.6 / 32:e2:65:d4:30:f6, M 10.9.0.105 / 2a:e7:ed:58:2b:17).
![ip addr des trois conteneurs](captures/1-env-ip-addr.png)

**Task 1.A — le script `task1a.py`** : paquet ARP forgé (op=1, « je suis B 10.9.0.6, ma MAC est celle de M »), variables d'adresses en tête.
![Script task1a.py](captures/1a-script-task1a.png)

**Task 1.A — cache ARP de A AVANT** : `arp -n` sur A montre 10.9.0.6 → 32:e2:65:d4:30:f6, la vraie MAC de B.
![Cache ARP avant](captures/1a-arp-avant.png)

**Task 1.A — cache ARP de A APRÈS** : après l'attaque, 10.9.0.6 → 2a:e7:ed:58:2b:17, la MAC de l'attaquant M : empoisonnement confirmé.
![Cache ARP après](captures/1a-arp-apres.png)

**Task 2 — MITM Telnet (Wireshark, Follow TCP Stream)** : identifiant `seed` et mot de passe `dees` lisibles en clair dans la session interceptée, suivis de l'invite de connexion réussie.
![MITM Telnet : identifiants en clair](captures/1-task2-mitm-telnet.png)

## Exercice 2 — DNS cache poisoning (T1557)

Labo SEED — Local DNS Attack Lab.

### Environnement
Conteneurs Docker sur le réseau local 10.9.0.0/24 :
- Machine utilisateur (victime) : `user-10.9.0.5`
- Serveur DNS local (résolveur, la cible) : `local-dns-server-10.9.0.53`
- Attaquant : `seed-attacker`
- Faux serveur de noms de l'attaquant : `attacker-ns-10.9.0.153`
- Bridge du réseau (côté VM) : `br-d2e810e274b2`

Cadre : tout en local dans la VM, sur le réseau Docker isolé du labo. Ce labo nécessite un accès Internet dans la VM (le résolveur local interroge les vrais serveurs autoritaires).

### Task 2 (+ 3/5) — Empoisonnement du cache DNS

**Fait**
Objectif : faire en sorte que, depuis la victime, `www.example.net` soit résolu vers l'adresse de l'attaquant (10.0.2.5) au lieu de la vraie, en falsifiant la réponse DNS.
Méthode : script Scapy `dns_sniff_spoof.py` lancé sur la VM (il écoute sur le bridge du réseau). Il sniffe les requêtes DNS (filtre `udp and dst port 53`) ; dès qu'une requête pour www.example.net passe, il fabrique une FAUSSE réponse et l'envoie, plus vite que le vrai serveur.
Corrections apportées au script : la condition de déclenchement contenait un lien Markdown parasite au lieu de `www.example.net` (remis en `www.example.net`, sinon le script ne déclenche jamais) ; interface d'écoute corrigée vers le bon bridge (`br-d2e810e274b2`).

Contenu de la fausse réponse (3 sections) :
- ANSWER : www.example.net → 10.0.2.5 (fausse IP, TTL 3 jours)
- AUTHORITY : example.net → ns1/ns2.example.net (faux serveurs de noms ⇒ Tasks 3/5, détourne toute la zone)
- ADDITIONAL : ns1.example.net → 1.2.3.4 ; ns2.example.net → 5.6.7.8

Le paquet copie l'identifiant (`id`) de la question et met `qr=1`, `aa=1` pour se faire passer pour une vraie réponse autoritaire.

Déroulement :
1. Vider le cache du résolveur : `rndc flush`
2. Lancer le script (sur la VM) : `sudo python3 dns_sniff_spoof.py`
3. Depuis la victime : `docker exec user-10.9.0.5 dig www.example.net`

**Observé**
Résultat du `dig` depuis la victime :
```
;; ANSWER SECTION:
www.example.net.   259200  IN  A   10.0.2.5
;; AUTHORITY SECTION:
example.net.       259200  IN  NS  ns1.example.net.
example.net.       259200  IN  NS  ns2.example.net.
;; ADDITIONAL SECTION:
ns1.example.net.   259200  IN  A   1.2.3.4
ns2.example.net.   259200  IN  A   5.6.7.8
;; SERVER: 10.9.0.53#53
```
⇒ La victime est bien REDIRIGÉE vers l'IP de l'attaquant (10.0.2.5), et la zone example.net est pointée vers les faux NS. (« fini quand » n°1 : atteint.)

Observation sur le cache du serveur : le dump du cache (`rndc dumpdb -cache`, puis `cat /var/cache/bind/dump.db`) ne contient PAS d'entrée durable pour example.net : on n'y voit que les adresses des serveurs racine.
Explication : le script répond directement à la requête de la victime (il se fait passer pour le résolveur et gagne la course), donc la victime reçoit la fausse réponse SANS que le résolveur BIND ne la retienne durablement en cache. De plus, BIND 9.16 résiste bien à l'empoisonnement durable (port source aléatoire, etc.).
⇒ En pratique : redirection réussie à chaque requête (spoofing de réponse), mais empoisonnement DURABLE du cache plus difficile qu'avant.
(Note : l'horloge du conteneur DNS est décalée — `$DATE` au 29 nov —, une bizarrerie du labo sans lien avec l'attaque.)

**Compris**
- DNS s'authentifie faiblement : une réponse est acceptée si elle correspond à la question (même id, mêmes ports) et arrive en premier. Un attaquant sur le réseau peut donc fabriquer une fausse réponse plus rapide ⇒ il envoie la victime où il veut.
- TTL : la fausse réponse annonce un TTL de 259200 s = 3 jours. C'est la durée pendant laquelle un cache resterait trompé une fois empoisonné.
- Faux NS (Tasks 3/5) : en falsifiant les enregistrements NS, ce n'est pas un seul nom qui est détourné mais TOUTE la zone example.net (tous ses sous-domaines).
- Pilier CIA menacé : surtout l'INTÉGRITÉ (la victime croit joindre le vrai site mais atterrit chez l'attaquant), et indirectement la CONFIDENTIALITÉ (le faux site peut capturer des données).

**Défenses**
- DNSSEC : signe cryptographiquement les réponses DNS ; une fausse réponse non signée (ou mal signée) est rejetée.
- Résolveur durci : port source aléatoire + 0x20 encoding, qui rendent la fausse réponse bien plus difficile à faire accepter.
- Segmenter / filtrer le réseau pour qu'un attaquant ne soit pas sur le même segment que le résolveur.

### Captures

**`dig www.example.net` depuis la victime** : la réponse renvoie l'IP de l'attaquant (10.0.2.5) en ANSWER, et les faux NS (ns1/ns2 → 1.2.3.4 / 5.6.7.8) en AUTHORITY/ADDITIONAL.
![dig renvoie la fausse adresse](captures/2-dig-fake-answer.png)

**Dump du cache du résolveur** (`cat /var/cache/bind/dump.db`) : on n'y voit que les serveurs racine, pas d'entrée durable pour example.net — l'attaque gagne la course sur chaque requête sans empoisonner durablement le cache de BIND.
![Dump du cache BIND](captures/2-cache-dump.png)

## Exercice 3 — SYN flood (déni de service) (T1499.001)

Labo SEED — TCP/IP Attack Lab.

### Environnement
Conteneurs Docker sur le réseau local isolé 10.9.0.0/24 :
- Victime : `victim-10.9.0.5` (serveur telnet, port 23)
- Users : `user1-10.9.0.6`, `user2-10.9.0.7`
- Attaquant : `seed-attacker`

Le labo DÉSACTIVE volontairement les SYN cookies sur la victime (`net.ipv4.tcp_syncookies = 0`).
Cadre : tout en local dans la VM, sur le réseau Docker isolé du labo.

### Task 1.1 — SYN flood en Python

**Fait**
Objectif : saturer la file des connexions « à moitié ouvertes » de la victime pour empêcher les connexions légitimes (déni de service).

Rappel du mécanisme :
- Ouverture TCP = poignée de main en 3 temps : SYN → SYN-ACK → ACK.
- Dès le SYN-ACK, le serveur RÉSERVE une place (connexion à moitié ouverte) en attendant l'ACK final.
- Le flood envoie des milliers de SYN sans jamais répondre → les places s'accumulent → la file se remplit → plus de place pour les vraies connexions.

Méthode : script Scapy (`synflood.py`) lancé depuis l'attaquant. Il envoie en boucle des SYN vers le port 23 de la victime, avec une fausse IP source aléatoire (`RandIP()`) à chaque paquet.
```python
ip  = IP(dst="10.9.0.5")
tcp = TCP(dport=23, flags="S")
pkt = ip/tcp
pkt[IP].src    = RandIP()      # fausse IP source
pkt[TCP].sport = RandShort()
send(pkt, loop=1, verbose=0)
```
Problème technique résolu en cours de route : le conteneur victime s'arrêtait aussitôt, car sa commande de démarrage lançait un `iptables` qui échouait (module noyau `filter` absent sur la Kali), ce qui coupait le reste (démarrage du telnet + maintien du conteneur). Corrigé (module chargé / commande rendue non bloquante) pour que la victime reste active.

**Observé**
- AVANT l'attaque : user1 se connecte normalement en telnet à la victime (prompt de login affiché).
- PENDANT le flood : `netstat -tn | grep SYN_RECV | wc -l` sur la victime montre les connexions à moitié ouvertes accumulées. Compteur observé : jusqu'à ~97, puis ~25 après réduction du backlog.
- MAIS : un utilisateur légitime (user2) arrivait ENCORE à se connecter.

**Observation / limite (point important du rapport)**
Le flood en Python/Scapy est TROP LENT pour saturer durablement la file d'attente d'un Linux récent : le compteur SYN_RECV monte (~97) mais se stabilise, car les anciennes entrées expirent aussi vite que les nouvelles arrivent → il reste toujours de la place pour une vraie connexion. Même en lançant plusieurs instances en parallèle et en réduisant le backlog, le déni de service COMPLET (blocage des connexions légitimes) n'a pas été atteint avec la version Python.
- ⇒ C'est exactement pour cela que le labo SEED fournit aussi une version en C, bien plus rapide (sautée ici : pas de compilateur). Un vrai outil (ex. hping3) ou la version C saturerait la file et bloquerait les connexions légitimes.
- ⇒ Leçon défensive : un grand backlog + un matériel rapide constituent déjà une première résistance à un flood lent ; mais la vraie protection reste les SYN cookies.

**Compris**
- Le serveur est vulnérable DÈS le SYN : il réserve des ressources avant même que la connexion soit confirmée par l'ACK final.
- SYN cookies : avec eux, le serveur ne réserve plus de ressource avant la fin de la poignée de main (il encode l'état dans le numéro de séquence du SYN-ACK). Résultat : les vraies connexions passent même quand la file est pleine → l'attaque est neutralisée.
- Réponse à la question de débrief (« pourquoi le labo désactive-t-il exprès une protection sur la victime ? ») : parce que SANS désactiver les SYN cookies, l'attaque ne fonctionne pas du tout. Le labo les coupe pour rendre la vulnérabilité observable — ce qui prouve, au passage, leur efficacité.
- Pilier CIA menacé : la DISPONIBILITÉ (le service devient inaccessible aux utilisateurs légitimes).

**Défenses**
- SYN cookies (la protection clé, celle que le labo désactive).
- Backlog plus grand et limitation de débit (rate limiting) des SYN.
- Anti-spoofing en bordure de réseau (rejeter les IP source falsifiées — ingress/egress filtering).
- Équipements / services anti-DDoS en amont pour un flood à grande échelle.

### Captures
<!-- À fournir si rejoué : compteur netstat SYN_RECV pendant le flood ; connexion légitime (user2). Le flood Python ne bloquant pas les connexions, la capture « connexion qui échoue » n'a pas été obtenue — voir l'observation/limite ci-dessus. -->

## Conclusion — ce que les trois attaques ont en commun
