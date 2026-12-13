# TP5 — Contrôle d'accès (OWASP Juice Shop) — Paule
Matricule : HE134869

> Fil rouge : une fois connecté, qu'est-ce qui m'empêche de voir/faire ce qui ne
> m'appartient pas ? AUTHENTIFICATION (prouver qui on est) vs AUTORISATION (ce
> qu'on a le droit de faire). Surtout A01 Broken Access Control.

## Mission 1 — Regarder le panier d'un autre (IDOR) · A01
- Méthode : DevTools (F12) → Session Storage → clé "bid" (identifiant de mon panier) ; valeur changée de ±1, puis panier rafraîchi.
- Résultat : le panier d'un AUTRE client s'affiche → flag code.
- Contrôle manquant côté serveur : le serveur ne vérifie pas que le panier demandé appartient à l'utilisateur connecté ; il fait confiance au "bid" envoyé par le client.
- Défense : vérifier côté serveur, À CHAQUE requête, que l'objet appartient à l'utilisateur. Un identifiant venu du client ne prouve rien. (IDOR — Insecure Direct Object Reference.)

### Captures — Mission 1
**Panier d'un autre client** : la clé `bid` du Session Storage changée en `5` affiche le panier d'un autre utilisateur → challenge « View Basket » résolu (flag code `aac58cc7…`).
![IDOR : panier d'un autre client + bid dans le Session Storage](captures/1-idor-panier-flag.png)

## Mission 2 — Se connecter en admin (mot de passe faible) · A07
- Email admin : admin@juice-sh.op (trouvé via les avis produits + domaine de la boutique).
- Outil : ffuf contre /rest/user/login, wordlist rockyou, FUZZ = password, filtre sur "Invalid email or password", match status 200.
- Mot de passe trouvé : admin123 (mot de passe faible).
- Observation : ffuf martèle le login en continu (45 req/sec) sans jamais être bloqué → AUCUN rate limiting.
- Défense (A07) : deux fautes cumulées — mot de passe faible + absence de rate limiting. Politique de mot de passe forte, limiter/ralentir les tentatives, MFA, pas de compte par défaut. Stockage haché, lent et salé (bcrypt, argon2).

### Captures — Mission 2
**Commande ffuf** : `ffuf -w rockyou.txt -X POST -u http://127.0.0.1:3001/rest/user/login` avec `password:"FUZZ"`, filtre `-fr 'Invalid email or password'` et `-mc 200`.
![ffuf : configuration du bruteforce sur le login](captures/2-ffuf-config.png)

**Mot de passe trouvé** : `admin123` (Status 200) — ffuf enchaîne les tentatives à 45 req/sec sans jamais être bloqué (aucun rate limiting).
![ffuf : mot de passe admin123 trouvé](captures/2-ffuf-admin123.png)

## Mission 2b — Se forger un compte admin (mass assignment) · A01
- Requête : POST /api/Users (inscription), envoyée à Repeater.
- Modification : ajout du champ "role":"admin" au niveau racine du JSON (+ email unique).
- Résultat : 201 Created avec "role":"admin" → compte admin fabriqué, à moi.
- Défense : le serveur ne doit jamais recopier en bloc les champs du client (mass assignment). Le champ "role" se fixe CÔTÉ SERVEUR ; liste blanche des champs acceptés. (ATT&CK : T1136 Create Account, Persistence.)

### Captures — Mission 2b
**Requête d'inscription trafiquée** : le JSON du `POST /api/Users` contient `"role":"admin"` ajouté à la racine → réponse `201 Created`.
![Burp : champ role:admin ajouté à l'inscription, 201 Created](captures/2b-burp-role-admin.png)

**Accès à la zone d'administration** : connectée avec ce compte, `/#/administration` s'ouvre et liste les utilisateurs → challenge « Admin Section » résolu (flag code `0f8ebf14…`).
![Page d'administration accessible](captures/2b-admin-section-flag.png)

## Mission 3 — Commande à total négatif (logique métier) · A06
- Requête : PUT /api/BasketItems/{id}, envoyée à Repeater.
- Modification : {"quantity":-100} (quantité négative). Le site l'interdit à l'écran, l'API l'accepte (réponse 200).
- Résultat : commande passée avec un total NÉGATIF → flag code.
- Défense (A06 Insecure Design) : valider la RÈGLE MÉTIER côté serveur (quantité > 0, total >= 0). Le validateur de type ne suffit pas ; c'est un défaut de conception.

### Captures — Mission 3
**Panier à quantité négative** : quantité `-100` acceptée par l'API → Total Price `-199¤`.
![Panier avec quantité -100 et total négatif](captures/3-panier-total-negatif.png)

**Commande validée** : l'achat part avec un total de `-198.01¤` → challenge « Payback Time » résolu (flag code `17890691…`).
![Commande à total négatif confirmée](captures/3-payback-time-flag.png)

## Rappel TP4 — Page d'administration (privilège vertical)
- /#/administration n'était pas protégée, juste CACHÉE (retirée du menu) ; seule barrière = un guard Angular côté client. Cacher une page = security by obscurity, pas un contrôle d'accès. L'autorisation se vérifie par rôle, côté serveur, sur chaque ressource (deny by default).

## Notions à nommer (démo / compétition)
- JWT forgé : un jeton doit être SIGNÉ et vérifié côté serveur ; un jeton alg:none (sans signature) doit être rejeté ; jamais de secret dans un jeton (base64 lisible par tous).
- CSRF : un autre site fait envoyer une requête par mon navigateur via ma session. Défense : jeton anti-CSRF lié à la session + SameSite=Strict/Secure + vérifier Origin/Referer.
- HPP : deux paramètres de même nom lus différemment par le validateur et le code. Défense : rejeter les doublons + contrôle d'accès au niveau de l'objet.
- A10 (erreur bavarde) : /rest/qwertz expose des détails internes. A02 (mauvaise config) : /metrics exposé sans contrôle.

## Ce que j'ai compris
- Authentification vs autorisation : s'authentifier ne dit rien sur ce qu'on a le DROIT de faire ; le contrôle d'accès est une étape distincte.
- Racine commune de toutes ces failles : l'application a fait confiance à une valeur fournie par le client (identifiant, champ, quantité, jeton) au lieu de la VÉRIFIER côté serveur.
- La règle : le contrôle d'accès se décide CÔTÉ SERVEUR, en refusant par défaut (deny by default), revérifié à chaque requête.
