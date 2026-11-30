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
| 10 | m.vandenberghe — employé(e) absent(e) du site, IT (auteur procédure VPN) | procedure-vpn.docx | exiftool (Creator / Last Modified By) | NON — fuite |
| 11 | j.lefevre = auteur du rapport (confirme login/e-mail du CEO) | rapport-2025.pdf | exiftool (Author) | NON — fuite |
| 12 | Compte Windows m.vandenberghe + arborescence C:\Users\m.vandenberghe\...\acme\procedures | procedure-vpn.docx (contenu) | lecture du docx | NON — fuite |
| 13 | Sophie Maes = responsable du VPN | procedure-vpn.docx | lecture du docx | NON — fuite |
| 14 | Wi-Fi invités : SSID ACME-Guest + mot de passe | post-it dans equipe-2024.jpg + QR code | observation / zbarimg | NON — fuite |
| 15 | Logiciel interne : Microsoft Word 2019 | rapport-2025.pdf | exiftool (Producer) | NON — fuite |
| 16 | Autoindex de /files/ activé (tout le dossier est listable) | notes.txt (TODO de m.vandenberghe) | lecture + navigation | NON — fuite de config |
| 17 | Projet interne en cours : migration VPN ; photos iPhone 13 / "ACME PhotoCam 2.0" | EXIF de equipe-2024.jpg | exiftool / file | NON — fuite |

## Flags
| # | Flag | Où (page / fichier) | Comment (outil / commande) |
|---|------|---------------------|----------------------------|
| 1 | ACME{html_source_oublie} | code source de la page d'accueil | commentaire HTML, Ctrl+U |
| 2 | ACME{robots_cache_le_backup} | /interne-old/ (pointé par robots.txt) | lecture de robots.txt + navigation |
| 3 | ACME{zoom_sur_le_post_it} | DANS la photo equipe-2024.jpg (post-it au mur) | observation visuelle |
| 4 | ACME{pdf_metadata_auteur} | champ Keywords de rapport-2025.pdf | exiftool |
| 5 | ACME{docx_chemin_interne} | contenu de procedure-vpn.docx | lecture du docx |
| 6 | ACME{exif_garde_tout} | champ User Comment d'une photo | exiftool |
| 7 | ACME{base64_facile_a_lire} | notes.txt (chaîne base64) | echo "..." \| base64 -d |
| 8 | ACME{qr_code_scanne} | qr.png (QR code Wi-Fi) | zbarimg qr.png |
| 9 | ACME{binwalk_zip_planque} | secret.txt caché dans logo.png (ZIP) | binwalk + unzip logo.png |
| 10 | (mission 6 — phishing kit) | | |

*(Numérotation par ordre de découverte, comme prévu par l'énoncé.)*

### Captures d'écran des flags

**Flag 1 — `ACME{html_source_oublie}`** : commentaire HTML oublié dans le code source de l'accueil (Ctrl+U)
![Flag 1 - commentaire HTML](captures/flag1-code-source.png)

**Flag 2 — `ACME{robots_cache_le_backup}`** : page `/interne-old/` (dossier signalé par `robots.txt`)
![Flag 2 - /interne-old/](captures/flag2-interne-old.png)

**Flag 3 — `ACME{zoom_sur_le_post_it}`** : post-it visible sur la photo `equipe-2024.jpg`
![Flag 3 - post-it](captures/flag3-post-it.png)

**Flag 4 — `ACME{pdf_metadata_auteur}`** : champ Keywords de `rapport-2025.pdf` (exiftool)
![Flag 4 - métadonnées du PDF](captures/flag4-pdf-keywords.png)

**Flag 5 — `ACME{docx_chemin_interne}`** : contenu de `procedure-vpn.docx` (`unzip -p … word/document.xml`)
![Flag 5 - chemin interne dans le docx](captures/flag5-docx-chemin-interne.png)

**Flag 6 — `ACME{exif_garde_tout}`** : champ User Comment d'une photo (exiftool)
![Flag 6 - EXIF User Comment](captures/flag6-exif-user-comment.png)

**Flag 7 — `ACME{base64_facile_a_lire}`** : jeton base64 dans `notes.txt`, décodé avec `base64 -d`
![Flag 7 - notes.txt](captures/flag7-notes-base64.png)
![Flag 7 - décodage base64](captures/flag7-base64-decode.png)

**Flag 8 — `ACME{qr_code_scanne}`** : QR code Wi-Fi lu avec `zbarimg`
![Flag 8 - QR code](captures/flag8-qr-code-zbarimg.png)

**Flag 9 — `ACME{binwalk_zip_planque}`** : ZIP caché dans `logo.png`, extrait avec `unzip`
![Flag 9 - ZIP caché dans logo.png](captures/flag9-binwalk-zip.png)

**Auteurs dans les métadonnées** (`j.lefevre`, `m.vandenberghe`) : preuve des fuites d'identifiants
![Auteurs dans les métadonnées](captures/metadonnees-auteurs.png)

### Pourquoi ces fuites sont dangereuses (en clair)
- **Code source / robots.txt (1-2) :** le code d'une page (Ctrl+U) et le robots.txt sont publics ; commentaires oubliés et dossiers "cachés" mènent droit aux coulisses.
- **GPS d'une photo (siège) :** un smartphone geotague les photos ; publier une façade non nettoyée publie l'adresse exacte.
- **Auteur d'un document :** le nom reste dans le fichier → logins (j.lefevre) et employé invisible (m.vandenberghe).
- **Chemin Windows :** C:\Users\m.vandenberghe\... révèle le format des identifiants → logins webmail/VPN devinables.
- **Post-it / QR Wi-Fi :** une photo de bureau ou un QR publié livrent le mot de passe du réseau.
- **Encoder ≠ chiffrer :** le base64 "a l'air" protégé mais se lit en une commande — zéro sécurité.
- **L'extension ne prouve rien :** logo.png était une vraie image… avec un ZIP clandestin derrière (binwalk le trouve).
- **Parade :** nettoyer les métadonnées (mat2), désactiver l'autoindex, ne jamais "cacher" un secret par simple encodage.

## Le profil de la cible
| Question du fraudeur | Réponse | Source |
|----------------------|---------|--------|
| Qui dois-je convaincre de faire un virement ? | Nadia Peeters (comptabilité) | page factures |
| Au nom de qui vais-je écrire ? | Jean Lefevre (CEO) | page équipe + auteur du rapport |
| Quelle adresse e-mail vais-je imiter ? (déduite) | j.lefevre@acme-be.example (format + confirmé par métadonnée Author) | raisonnement + rapport-2025.pdf |
| Quand frapper ? | un vendredi (jour des paiements) | page factures |
| Quels détails internes rendront mon message crédible ? (>=2) | adresse du siège ; procédure VPN gérée par Sophie Maes ; compte Windows m.vandenberghe ; projet "migration VPN" en cours ; Word 2019 | siege.jpg / procedure-vpn.docx / equipe-2024.jpg |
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
