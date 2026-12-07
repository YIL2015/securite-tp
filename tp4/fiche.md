# TP4 — Sécurité web (OWASP Juice Shop) — Paule

> Question fil rouge : à quel moment une donnée envoyée devient-elle une
> instruction exécutée par le serveur (SQL) ou le navigateur (XSS) ?

## Mission 1 — Se connecter en admin sans mot de passe (SQL injection) · A05
- **Requête interceptée** : POST /rest/user/login (corps JSON : {"email":"...","password":"..."}), capturée dans Burp puis envoyée à Repeater.
- **Payload utilisé** (champ email) : `' OR 1=1--`
- **Pourquoi l'appli valide une identité sans mot de passe valide** : la saisie est collée directement dans la requête SQL. Le `--` commente la vérification du mot de passe (AND password=...) et `OR 1=1` rend la condition toujours vraie → la base renvoie le premier utilisateur (l'admin), et l'appli lui émet un token. La base n'a jamais vérifié de mot de passe.
- **Preuve** : réponse Repeater renvoyant un token JWT + "umail":"admin@juice-sh.op" (au lieu de "Invalid email or password"). (capture requête + réponse)
- **Défense** : requête paramétrée (prepared statement) — la saisie est envoyée séparément du code SQL, donc `' OR 1=1--` serait traité comme un simple email littéral sans changer le sens de la requête. En appui : compte BDD aux droits minimaux. Échapper à la main ne suffit pas.

### Captures — Mission 1
**Burp Repeater — requête + réponse** : le champ `email` contient `' OR 1=1--`, un mot de passe quelconque (`test123`), et la réponse renvoie un token JWT avec `"umail":"admin@juice-sh.op"` → connexion en admin sans mot de passe valide.
![Burp Repeater : injection SQL sur le login, réponse avec token admin](captures/1-burp-sqli-login.png)

**Zoom** sur le payload et la réponse (token JWT + `umail: admin@juice-sh.op`).
![Zoom sur le payload et le token](captures/1-burp-sqli-token-zoom.png)

## Mission 2 — Lire plus que ce que la boutique affiche (UNION) · A05
- Paramètre vulnérable (la recherche) :
- Erreur contrôlée provoquée :
- Nombre de colonnes déduit :
- Payload UNION utilisé :
- Donnée extraite :
- Conclusion de sqlmap (comparée à mon raisonnement manuel) :
- **Défenses** : (1) requête paramétrée (corrige la faille) ; (2) messages d'erreur avares (une appli qui affiche ses erreurs SQL révèle le nb de colonnes).

## Bonus — Du hash au mot de passe · A04
- Hash récupéré (MD5, sans sel) :
- Mot de passe d'origine retrouvé :
- Méthode (dictionnaire / rainbow table) + temps :
- Pourquoi c'est si rapide :
- **Parade** : jamais de hash rapide (MD5, SHA-1) pour un mot de passe. Fonction lente et salée (bcrypt, argon2). Le sel unique rend les rainbow tables inutiles ; la lenteur rend le brute force trop coûteux.

## Mission 3 — Faire exécuter son code chez un autre (XSS) · A05
- DOM XSS (champ de recherche) — payload, où il s'exécute :
- XSS stockée (email d'un compte de test) — payload :
- Qui a envoyé le code / qui l'exécute / pourquoi le stockage change l'ampleur :
- Différence XSS déclenchée par ma propre URL vs par un autre qui consulte une donnée stockée :
- **Défense** : encoder la sortie selon le contexte (HTML / attribut / JS). En appui : cookies HttpOnly (le JS ne lit plus la session) + CSP.

## Finale — BeEF en binôme (bonus)
- Comment le hook BeEF est arrivé chez la victime (via la XSS stockée) :
- 2 actions réalisées sur le navigateur de la victime :
- **Défense** : pas de XSS = pas de hook (encodage en sortie). En profondeur : CSP + cookies HttpOnly/SameSite/Secure.

## Ce que j'ai compris
- Quand une donnée devient une instruction :
- Transport (HTTPS) vs sécurité de l'application :
- La forme commune des 3 attaques et leur parade : ne jamais croire la saisie, neutraliser en sortie, donner le moins de droits possible.
