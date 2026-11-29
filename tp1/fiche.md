# TP1 — Fiche de renseignement ACME-BE — Paule

## Trouvailles
| # | Information | Source (page / fichier) | Méthode (outil, commande) | Fuite volontaire ? |
|---|-------------|-------------------------|---------------------------|--------------------|
| 1 | Jean Lefevre — CEO (le dirigeant) | page équipe / accueil | navigateur | Oui (volontaire) |
| 2 | Sophie Maes — Responsable IT — s.maes@acme-be.example | page équipe | navigateur | Oui (volontaire) |
| 3 | Karim Haddad — Développeur — k.haddad@acme-be.example | page équipe | navigateur | Oui (volontaire) |
| 4 | Nadia Peeters — Comptabilité — factures@acme-be.example | page factures / contact | navigateur | Oui (volontaire) |
| 5 | Format des e-mails : initiale_du_prénom.nom@acme-be.example | déduit des adresses visibles | raisonnement | Oui (déductible) |
| 6 | Les paiements sont traités chaque vendredi | page factures | navigateur | Oui (volontaire) |
| 7 | Chemin interne /interne-old/ (ancienne sauvegarde) | commentaire HTML + robots.txt | Ctrl+U / robots.txt | NON — fuite |
| 8 | Note de migration interne oubliée | /interne-old/ | navigateur | NON — fuite |

## Flags
| # | Flag | Où (page / fichier) | Comment (outil / commande) |
|---|------|---------------------|----------------------------|
| 1 | ACME{html_source_oublie} | code source de la page d'accueil | commentaire HTML, vu avec Ctrl+U |
| 2 | ACME{robots_cache_le_backup} | dossier /interne-old/ (pointé par robots.txt) | lecture de robots.txt puis navigation vers le dossier |

### Pourquoi ces fuites sont dangereuses (en clair)
- **Flag 1 — commentaire HTML oublié :** le code source d'une page est visible par TOUT LE MONDE (il suffit de Ctrl+U). Un commentaire laissé par un développeur y trahit des infos internes — ici un dossier secret (/interne-old/) et les initiales de Karim. L'attaquant obtient un plan des coulisses sans rien pirater.
- **Flag 2 — robots.txt :** ce fichier est public et sert à dire aux moteurs de recherche « n'indexez pas ces dossiers ». Mais du coup il LISTE les dossiers secrets. Au lieu de cacher la sauvegarde, il indique exactement où elle est. Un attaquant lit robots.txt en tout premier.
- **Idée clé :** une info publiée volontairement (un e-mail sur la page équipe) est un risque assumé ; une fuite (commentaire, robots.txt) est incontrôlée et souvent plus juteuse, car elle mène à ce qui est caché.

## Le profil de la cible
| Question du fraudeur | Réponse | Source |
|----------------------|---------|--------|
| Qui dois-je convaincre de faire un virement ? | Nadia Peeters (comptabilité) | page factures |
| Au nom de qui vais-je écrire ? | Jean Lefevre (CEO) | page équipe |
| Quelle adresse e-mail vais-je imiter ? (déduite) | j.lefevre@acme-be.example (déduite du format initiale.nom) | raisonnement sur le format |
| Quand frapper ? | un vendredi (jour habituel des paiements) | page factures |
| Quels détails internes rendront mon message crédible ? (>=2) | dossier /interne-old/ ; note interne signée (KH) = Karim | commentaire HTML / robots.txt |
| Par quel portail l'employé se connecte-t-il ? | (à trouver — mission 4) | - |

Maillon le plus facile à casser pour ACME : (à compléter à la fin)

## Le phishing kit (mission 6)
- Ce qui trahissait le faux portail :
- Pourquoi le MFA protège :
- Pourquoi un gestionnaire de mots de passe protège :

## Recommandations pour ACME (3, dont une anti-phishing)
1.
2.
3. (anti-phishing)

## Une action pour moi
-
