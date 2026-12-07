# TP4 — Sécurité web (OWASP Juice Shop) — Paule

> Question fil rouge : à quel moment une donnée envoyée devient-elle une
> instruction exécutée par le serveur (SQL) ou le navigateur (XSS) ?

## Mission 1 — Se connecter en admin sans mot de passe (SQL injection) · A05
- **Requête interceptée** : POST /rest/user/login (corps JSON {"email":"...","password":"..."}), envoyée à Repeater.
- **Payload** (champ email) : `' OR 1=1--`  (ou ciblé : `admin@juice-sh.op'--`)
- **Pourquoi l'appli valide une identité sans mot de passe valide** : la saisie est collée directement dans la requête SQL. `--` commente la vérification du mot de passe et `OR 1=1` rend la condition toujours vraie → la base renvoie le premier utilisateur (l'admin), et l'appli lui émet un token. La base n'a jamais vérifié de mot de passe.
- **Preuve** : réponse renvoyant un token JWT + "umail":"admin@juice-sh.op" (au lieu de "Invalid email or password").
- **Défense** : requête paramétrée (la saisie est envoyée séparément du code SQL → `' OR 1=1--` serait traité comme un email littéral). En appui : compte BDD aux droits minimaux. Échapper à la main ne suffit pas.

### Captures — Mission 1
**Burp Repeater — requête + réponse** : le champ `email` contient `' OR 1=1--`, un mot de passe quelconque (`test123`), et la réponse renvoie un token JWT avec `"umail":"admin@juice-sh.op"` → connexion en admin sans mot de passe valide.
![Burp Repeater : injection SQL sur le login, réponse avec token admin](captures/1-burp-sqli-login.png)

**Zoom** sur le payload et la réponse (token JWT + `umail: admin@juice-sh.op`).
![Zoom sur le payload et le token](captures/1-burp-sqli-token-zoom.png)

## Mission 2 — Lire plus que ce que la boutique affiche (UNION) · A05
- **Paramètre vulnérable** : q, dans GET /rest/products/search?q=...
- **Erreur contrôlée** : ajout d'une apostrophe (q=apple') → SQLITE_ERROR qui révèle la requête complète : SELECT * FROM Products WHERE ((name LIKE '%...%' OR description LIKE '%...%') AND deletedAt IS NULL) ORDER BY name.
- **Nombre de colonnes** : 10, déduit avec `a')) ORDER BY 50--` → erreur "1st ORDER BY term out of range - should be between 1 and 10".
- **Payload UNION** : `a')) UNION SELECT id,email,password,'4','5','6','7','8','9','10' FROM Users--`
- **Donnée extraite** : les emails et les mots de passe (hachés MD5) de la table Users, affichés comme de faux "produits".
- **Conclusion sqlmap** : sqlmap n'a PAS détecté la faille — ni par défaut, ni en lui donnant le contexte (--prefix="'))"), ni au niveau/risque max ; ses payloads lourds ont même rendu Juice Shop injoignable. => Mon raisonnement manuel a réussi chirurgicalement là où l'outil a échoué et fait du bruit. L'outil amplifie une hypothèse, il ne la trouve pas à ma place.
- **Défenses** : (1) requête paramétrée (corrige la faille) ; (2) messages d'erreur avares (une appli qui affiche ses erreurs SQL révèle le nombre de colonnes).

### Captures — Mission 2
**Erreur contrôlée → requête révélée** : `q=apple'` provoque un `SQLITE_ERROR` qui affiche la requête complète (`SELECT * FROM Products WHERE ((name LIKE ... OR description LIKE ...) AND deletedAt IS NULL) ORDER BY name`).
![Erreur SQLite révélant la requête](captures/2-erreur-sql-requete-revelee.png)

**Nombre de colonnes = 10** : `ORDER BY 50--` renvoie « 1st ORDER BY term out of range - should be between 1 and 10 ».
![ORDER BY hors limite : 10 colonnes](captures/2-colonnes-order-by.png)

**Vérification par UNION** : un nombre de colonnes incorrect renvoie « SELECTs to the left and right of UNION do not have the same number of result columns ».
![UNION : colonnes non concordantes](captures/2-union-colonnes-mismatch.png)

**Payload UNION final** (requête) : `a')) UNION SELECT id,email,password,'4',...,'10' FROM Users--`.
![Requête UNION injectée](captures/2-union-payload.png)

**Données extraites** : emails + mots de passe (hachés MD5) de la table Users, affichés comme de faux « produits ».
![Emails et hash MD5 extraits](captures/2-donnees-extraites.png)

**sqlmap n'a pas trouvé la faille** : paramètre `q` jugé non injectable (même au niveau/risque élevé).
![sqlmap : paramètre non injectable](captures/2-sqlmap-echec.png)

**sqlmap a fait du bruit** : ses payloads lourds ont rendu Juice Shop injoignable (« Connection refused », 19 erreurs 500).
![sqlmap rend l'appli injoignable](captures/2-sqlmap-injoignable.png)


## Mission 3 — Faire exécuter son code chez un autre (XSS) · A05
- **DOM XSS** (champ de recherche) : payload `<iframe src="javascript:alert('xss')">`. S'exécute dans MA propre page (déclenchée par ma propre saisie).
- **XSS stockée** : compte de test créé via Repeater (POST /api/Users, 201 Created) avec email = `<iframe src=javascript:alert('xss')>`. Code enregistré en base.
- **Déclenchement** : connectée en admin (injection SQL de la Mission 1), ouverture de /#/administration → l'email piégé s'affiche → l'alerte s'exécute dans le navigateur de l'ADMIN.
- **Qui envoie / qui exécute / ampleur** : c'est moi qui ai envoyé le code (via l'email du compte) ; c'est l'admin qui l'exécute, dans son navigateur, sans action particulière ; le stockage change l'ampleur car le code touche TOUS ceux qui consultent la donnée, à leur insu.
- **Différence** : XSS reflétée/DOM = déclenchée par ma propre URL/saisie (je m'attaque moi-même) ; XSS stockée = déclenchée quand un autre consulte une donnée enregistrée (bien plus grave).
- **Défense** : encoder la sortie selon le contexte (HTML / attribut / JS) pour que le texte reste du texte. En appui : cookies HttpOnly (le JS ne lit plus la session) + CSP.

### Captures — Mission 3
**DOM XSS** : `/#/search?q=<iframe src=javascript:alert('xss')>` → l'alerte « xss » s'exécute dans ma propre page.
![DOM XSS : alerte dans ma page](captures/3-domxss-alert.png)

**Payload** saisi dans le champ de recherche (zoom).
![Payload iframe dans la recherche](captures/3-domxss-payload-zoom.png)

**XSS stockée** : connectée en admin, l'ouverture de `/#/administration` affiche l'email piégé → l'alerte s'exécute dans le navigateur de l'ADMIN.
![XSS stockée déclenchée sur la page admin](captures/3-storedxss-admin.png)


## Bonus — Du hash au mot de passe · A04
(facultatif — non réalisé)
- Parade : jamais de hash rapide (MD5, SHA-1) pour un mot de passe ; fonction lente et salée (bcrypt, argon2). Le sel unique rend les rainbow tables inutiles ; la lenteur rend le brute force trop coûteux.

## Finale — BeEF en binôme
(facultatif — non réalisé)
- Défense : pas de XSS = pas de hook (encodage en sortie) ; en profondeur CSP + cookies HttpOnly/SameSite/Secure.

## Ce que j'ai compris
- **Quand une donnée devient une instruction** : dès qu'elle est insérée dans du code (une requête SQL, ou le HTML d'une page) sans être neutralisée. SQLi → la base exécute ; XSS → le navigateur exécute.
- **Transport (HTTPS) vs sécurité de l'application** : HTTPS chiffre le transport, mais ne protège PAS de la qualité du code — une XSS s'exécute une fois la page déchiffrée, cadenas vert ou pas.
- **La forme commune des 3 attaques et leur parade** : ne jamais croire la saisie sur parole, neutraliser en sortie (requête paramétrée / output encoding), donner le moins de droits possible.
