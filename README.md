# Cours de sécurité — Rendus de TP (2026-2027)

| TP | Sujet | Énoncé | Rendu |
|----|-------|--------|-------|
| TP1 | OSINT | [tp1/TP1-osint_enonce.pdf](tp1/TP1-osint_enonce.pdf) | [tp1/fiche.md](tp1/fiche.md) |
| TP2 | Reconnaissance réseau | [TP2-reconnaissance-reseau_enonce.pdf](TP2-reconnaissance-reseau_enonce.pdf) | — |
| TP3 | Attaques réseau | [TP3-attaques-reseau_enonce.pdf](TP3-attaques-reseau_enonce.pdf) | — |
| TP4 | Web OWASP (1) | [TP4-web-owasp-1_enonce.pdf](TP4-web-owasp-1_enonce.pdf) | — |
| TP5 | Web OWASP (2) — contrôle d'accès | [TP5-web-owasp-2-controle-acces_enonce.pdf](TP5-web-owasp-2-controle-acces_enonce.pdf) | — |
| — | Firewalls et tunnels | [TP - Firewalls et tunnels.pdf](TP%20-%20Firewalls%20et%20tunnels.pdf) | — |

## Envoyer un rendu (Kali ou PC)

Une seule commande, qui ajoute, commite, synchronise, pousse **et vérifie** :

```bash
./rendre.sh "Rendu TP2"        # sur Kali
bash rendre.sh "Rendu TP2"     # sur le PC (Git Bash)
```

Elle affiche ✅ si tout est bien sur GitHub, ❌ sinon (avec la raison).
Pour récupérer sur une machine le travail fait sur l'autre : `git pull`.
