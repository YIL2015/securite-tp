# TP1 — Fiche de renseignement ACME-BE — Paule

## Trouvailles
| # | Information | Source (page / fichier) | Méthode (outil, commande) | Fuite volontaire ? |
|---|-------------|-------------------------|---------------------------|--------------------|
| 1 | Jean Lefevre — CEO (le dirigeant) | page équipe / accueil | navigateur | Oui (volontaire) |
| 2 | Sophie Maes — Responsable IT — s.maes@acme-be.example | page équipe | navigateur | Oui (volontaire) |
| 3 | Karim Haddad — Développeur — k.haddad@acme-be.example | page équipe | navigateur | Oui (volontaire) |
| 4 | Nadia Peeters — Comptabilité — factures@acme-be.example | page factures | navigateur | Oui (volontaire) |
| 5 | Format des e-mails : initiale_prénom.nom@acme-be.example | déduit des adresses visibles | raisonnement | Oui (déductible) |
| 6 | Paiements traités chaque vendredi | page factures | navigateur | Oui (volontaire) |
| 7 | Chemin interne /interne-old/ (ancienne sauvegarde) | commentaire HTML + robots.txt | Ctrl+U / robots.txt | NON — fuite |
| 8 | Note de migration interne oubliée | /interne-old/ | navigateur | NON — fuite |
| 9 | Siège : Passage de l'Ergot 38, 1348 Ottignies-Louvain-la-Neuve | siege.jpg (GPS) | exiftool -GPSPosition + Google Maps | NON — fuite (geotag) |
| 10 | m.vandenberghe — employé(e) absent(e) du site, IT (auteur de la procédure VPN) | procedure-vpn.docx | exiftool (Creator / Last Modified By) | NON — fuite |
| 11 | j.lefevre = auteur du rapport (confirme le login/e-mail du CEO) | rapport-2025.pdf | exiftool (Author) | NON — fuite |
| 12 | Compte Windows m.vandenberghe + arborescence C:\Users\m.vandenberghe\...\acme\procedures | procedure-vpn.docx (contenu) | lecture du docx | NON — fuite |
| 13 | Sophie Maes = responsable du VPN | procedure-vpn.docx | lecture du docx | NON — fuite |
| 14 | Wi-Fi invités : SSID ACME-Guest + mot de passe | post-it visible dans equipe-2024.jpg | observation de l'image | NON — fuite |
| 15 | Logiciel interne : Microsoft Word 2019 | rapport-2025.pdf | exiftool (Producer) | NON — fuite |

## Flags
| # | Flag | Où (page / fichier) | Comment (outil / commande) |
|---|------|---------------------|----------------------------|
| 1 | ACME{html_source_oublie} | code source de la page d'accueil | commentaire HTML, Ctrl+U |
| 2 | ACME{robots_cache_le_backup} | dossier /interne-old/ (pointé par robots.txt) | lecture de robots.txt puis navigation |
| 3 | ACME{zoom_sur_le_post_it} | DANS la photo equipe-2024.jpg (post-it au mur) | observation visuelle de l'image |
| 4 | ACME{pdf_metadata_auteur} | champ Keywords de rapport-2025.pdf | exiftool |
| 5 | ACME{docx_chemin_interne} | contenu de procedure-vpn.docx | lecture du docx |
| 6 | ACME{exif_garde_tout} | champ User Comment d'une photo | exiftool |
| 7 | (mission 3 — image cachée) | | |
| 8 | (mission 3 — chaîne base64) | | |
| 9 | (mission 3 — QR code) | | |
| 10 | (mission 6 — phishing kit) | | |

*(Remarque : la numérotation des flags suit l'ordre de découverte, pas l'ordre des missions — comme prévu par l'énoncé.)*

### Captures d'écran des flags

**Flag 3 — `ACME{zoom_sur_le_post_it}`** : post-it visible sur la photo `equipe-2024.jpg`
![Flag 3 - post-it](captures/flag3-post-it.png)

**Flag 4 — `ACME{pdf_metadata_auteur}`** : champ Keywords de `rapport-2025.pdf` (exiftool)
![Flag 4 - métadonnées du PDF](captures/flag4-pdf-keywords.png)

**Flag 5 — `ACME{docx_chemin_interne}`** : contenu de `procedure-vpn.docx` (`unzip -p … word/document.xml`)
![Flag 5 - chemin interne dans le docx](captures/flag5-docx-chemin-interne.png)

**Flag 6 — `ACME{exif_garde_tout}`** : champ User Comment d'une photo (exiftool)
![Flag 6 - EXIF User Comment](captures/flag6-exif-user-comment.png)

**Auteurs dans les métadonnées** (`j.lefevre`, `m.vandenberghe`) : preuve des fuites d'identifiants
![Auteurs dans les métadonnées](captures/metadonnees-auteurs.png)

### Pourquoi ces fuites sont dangereuses (en clair)
- **Code source / robots.txt (flags 1-2) :** tout le monde peut lire le code d'une page (Ctrl+U) et le robots.txt. Commentaires oubliés et dossiers "cachés" y mènent droit aux coulisses.
- **GPS d'une photo (siège) :** un smartphone marque chaque photo avec le lieu de prise de vue (geotag). Publier une photo de façade sans la nettoyer, c'est publier l'adresse exacte du bâtiment → crédibilité physique pour l'arnaque.
- **Auteur d'un document (PDF/docx) :** le nom de l'auteur reste inscrit dans le fichier. Il révèle les logins (j.lefevre) et même un employé invisible sur le site (m.vandenberghe).
- **Chemin Windows dans le doc :** C:\Users\m.vandenberghe\... donne le format des identifiants de l'entreprise → un fraudeur devine les logins webmail/VPN de chacun.
- **Post-it sur une photo de bureau :** on photographie un bureau sans voir ce qui traîne au mur → on diffuse un mot de passe Wi-Fi. "EXIF garde tout", et l'image aussi.
- **La parade existe :** nettoyer les métadonnées avant publication (outil mat2, vu en mission 7).

## Le profil de la cible
| Question du fraudeur | Réponse | Source |
|----------------------|---------|--------|
| Qui dois-je convaincre de faire un virement ? | Nadia Peeters (comptabilité) | page factures |
| Au nom de qui vais-je écrire ? | Jean Lefevre (CEO) | page équipe + auteur du rapport |
| Quelle adresse e-mail vais-je imiter ? (déduite) | j.lefevre@acme-be.example (format + confirmé par la métadonnée Author du PDF) | raisonnement + rapport-2025.pdf |
| Quand frapper ? | un vendredi (jour habituel des paiements) | page factures |
| Quels détails internes rendront mon message crédible ? (>=2) | adresse du siège (Passage de l'Ergot 38) ; procédure VPN gérée par Sophie Maes ; compte Windows m.vandenberghe ; logiciel Word 2019 | siege.jpg / procedure-vpn.docx / rapport-2025.pdf |
| Par quel portail l'employé se connecte-t-il ? | webmail / VPN (à confirmer missions 4 et 6) | - |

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
