# TP6 — Firewalls et VPNs (pfSense) — Paule
Matricule : HE134869

> Question fil rouge : quel trafic mon firewall laisse-t-il passer, et comment
> relier deux réseaux (ou un poste distant) sans exposer ce qui circule ?

## Mon environnement
| Élément | Valeur |
|---------|--------|
| N° de groupe (xx) | … |
| pfSense — interface WAN | 172.31.90.xx/24 |
| pfSense — interface LAN | 172.31.80.…/24 |
| pfSense — interface vmNet (OPT) | …/… |
| Serveur (dans le vmNet) | … |
| Accès public (PAT du firewall enseignant) | 193.190.65.82:119xx → 172.31.90.xx:1194 |
| Groupe partenaire (IPsec) | groupe … — WAN …, réseau serveur … |

## Rappel — Comment le firewall traite un paquet
1. **Session existante ?** (table des sessions : src ip:port ↔ dst ip:port) → si oui, le paquet suit la session sans relire les règles.
2. **Route existante ?** → sinon le paquet est supprimé (éventuellement loggé).
3. **Policy existante ?** → première règle qui correspond, son action s'applique (allow → ajout dans la table des sessions) ; aucune règle → action par défaut (généralement drop + log).
- **Drop** = suppression silencieuse ; **Reject/Reset** = suppression + TCP RST renvoyé à la source.
- Critères minimaux : interface/zone, IP source/destination, port de destination (couche 4). Firewalls avancés : application, utilisateur, FQDN, profil machine.

## Partie 1 — OpenVPN (accès distant)
### Configuration du serveur (pfSense)
- Assistant / CA + certificat serveur : …
- Protocole / port : UDP 1194 (exposé en 193.190.65.82:119xx)
- Réseau du tunnel (IPv4 Tunnel Network) : …/24
- Réseau(x) local(aux) accessible(s) : …
- Chiffrement / authentification : … (TLS, certificats, utilisateur…)
- **Règle WAN** ajoutée : autoriser UDP 1194 vers l'adresse WAN.
- **Règle sur l'interface OpenVPN** : autoriser le réseau du tunnel vers le serveur (…).

### Client (ordinateur personnel)
- Export de la configuration client (`.ovpn`) ; `remote 193.190.65.82 119xx` (couche NAT prise en compte).
- Adresse obtenue dans le tunnel : …

### Validation
- Prise de contrôle à distance du serveur (SSH / RDP) depuis le PC personnel : …

### Captures — OpenVPN
<!-- ![Serveur OpenVPN pfSense](captures/1-openvpn-serveur.png) -->
<!-- ![Règles firewall WAN + OpenVPN](captures/1-openvpn-regles.png) -->
<!-- ![Client connecté](captures/1-openvpn-client-connecte.png) -->
<!-- ![Accès distant au serveur](captures/1-openvpn-acces-serveur.png) -->

## Partie 2 — IPsec (site à site, avec le groupe …)
### Phase 1 (IKE)
| Paramètre | Valeur choisie | Pourquoi |
|-----------|----------------|----------|
| Version IKE | IKEv2 | plus sûre et plus simple que IKEv1 |
| Passerelle distante | … | WAN du groupe partenaire |
| Authentification | PSK (… caractères) / certificats (bonus) | PSK à éviter ; si utilisée, longue et alphanumérique |
| Chiffrement | AES-256-GCM / … | |
| Hachage | SHA-256 / … | intégrité |
| Groupe DH | 14 (ou 19/20/21…) | un numéro plus élevé n'est pas forcément plus fort (22 < 14) |
| Durée de vie | … s | |

### Phase 2 (ESP)
| Paramètre | Valeur choisie |
|-----------|----------------|
| Protocole | ESP (AH = legacy, ne chiffre pas) |
| Mode | Tunnel |
| Sélection des paquets | réseau local … ↔ réseau distant … (policy based) |
| Chiffrement / hachage | … |
| PFS (groupe DH) | … (clé éphémère : protège contre « harvest now, decrypt later ») |
| Durée de vie | … s |

### Règles firewall
- WAN : autoriser UDP 500 (IKE), UDP 4500 (NAT-T) et ESP depuis la passerelle du partenaire.
- Interface IPsec : autoriser le réseau distant vers mon serveur (ICMP au minimum).

### Validation
- `ping` depuis mon serveur vers le serveur du partenaire : …
- Statut IPsec (Status > IPsec) : Phase 1 et Phase 2 établies.

### Bonus — Authentification par certificats
- … (CA commune ou échange des CA, certificat par passerelle, identifiants = DN/FQDN)

### Captures — IPsec
<!-- ![Phase 1](captures/2-ipsec-phase1.png) -->
<!-- ![Phase 2](captures/2-ipsec-phase2.png) -->
<!-- ![Statut IPsec établi](captures/2-ipsec-status.png) -->
<!-- ![Ping vers le serveur du partenaire](captures/2-ipsec-ping.png) -->

## Partie 3 (bonus) — NAT à travers le tunnel
- **Sous-réseau dédié au NAT** : … (ne chevauche ni mes réseaux ni ceux du partenaire)
- **SNAT** (cacher mes IP internes) : source … → traduite en …
- **DNAT** (cacher l'IP de mon serveur) : … → …
- **Adaptation du tunnel** : la Phase 2 annonce désormais le réseau traduit (… ↔ …).
- **Validation** : ping de mon serveur vers le partenaire : … ; ping du partenaire vers mon serveur (via l'IP traduite) : …

### Captures — NAT
<!-- ![Règles SNAT / DNAT](captures/3-nat-regles.png) -->
<!-- ![Ping dans les deux sens](captures/3-nat-ping.png) -->

## Ce que j'ai compris
- **Firewall vs routeur** : le firewall route aussi, mais il décide en plus, paquet par paquet ou session par session, de ce qui a le droit de passer (deny by default).
- **Tunnel ≠ chiffrement** : un tunnel encapsule ; seuls certains protocoles (IPsec ESP, OpenVPN, WireGuard) chiffrent réellement.
- **OpenVPN vs IPsec** : OpenVPN (TLS) sert surtout à l'accès distant d'un poste ; IPsec relie deux sites fixes (deux phases IKE).
- **SNAT / DNAT / PAT** : changer la source, la destination ou le port permet de masquer l'adressage interne et de résoudre les chevauchements de réseaux sans dépendre de l'autre équipe.
