# TP3 — Attaques réseau : ARP, DNS, TCP — Paule
Matricule : 134869

> Pour chaque exercice : ce que j'ai **fait**, ce que j'ai **observé**, ce que j'ai **compris**, avec les captures des moments clés.

## Exercice 1 — ARP cache poisoning, puis MITM (T1557.002, T1040)

### Fait

### Observé
- Task 1A (request) :
- Task 1B (reply) :
- Task 1C (gratuitous ARP) :
- Task 2 (MITM Telnet + Wireshark) :

### Compris
- Sur quoi repose la confiance d'ARP, et l'attaquant peut-il l'imiter ?
- Pourquoi une request forgée et une reply non sollicitée n'ont pas le même effet :
- Ce qui aurait empêché de lire le mot de passe :
- Défense :
- Pilier CIA menacé :

### Captures
<!-- À fournir : cache ARP de la victime AVANT / APRÈS ; Wireshark où l'on lit identifiant + mot de passe -->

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
