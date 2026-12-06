# TP3 — Attaques réseau : ARP, DNS, TCP — Paule
Matricule : 134869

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

### Fait

### Observé

### Compris
- Sur quoi repose la confiance du DNS ?
- Rôle du faux NS (section additionnelle) : toute une zone détournée
- Combien de temps la victime reste trompée (TTL), et pour quels noms :
- Défense :
- Pilier CIA menacé :

### Captures
<!-- À fournir : dig qui renvoie la fausse adresse ; fausses entrées dans le cache du serveur -->

## Exercice 3 — SYN flood (T1499.001)

### Fait

### Observé

### Compris
- Pourquoi le serveur est vulnérable dès le SYN :
- Pourquoi le labo désactive exprès une protection sur la victime :
- SYN cookies (Task 1.3) :
- Pilier CIA menacé :

### Captures
<!-- À fournir : nombre de connexions SYN_RECV pendant le flood ; connexion légitime qui échoue (puis réussit après l'arrêt) -->

## Conclusion — ce que les trois attaques ont en commun
