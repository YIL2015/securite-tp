#!/usr/bin/env bash
# Envoie TOUT le travail sur GitHub en une seule commande, puis vérifie.
# Usage : ./rendre.sh "message du commit"      (Kali)
#         bash rendre.sh "message du commit"   (PC Windows, Git Bash)
set -u
cd "$(dirname "$0")" || exit 1

msg="${1:-Mise à jour des rendus ($(date '+%Y-%m-%d %H:%M'))}"

echo "==> Ajout de tous les fichiers modifiés"
git add -A

if git diff --cached --quiet; then
  echo "    (rien de nouveau à commiter)"
else
  echo "==> Commit : $msg"
  git commit -q -m "$msg" || { echo "❌ Le commit a échoué."; exit 1; }
fi

echo "==> Récupération des changements de GitHub"
git pull -q --rebase origin main || {
  echo "❌ Conflit avec la version GitHub. Corrige les fichiers indiqués,"
  echo "   puis : git add <fichier> && git rebase --continue && ./rendre.sh"
  exit 1
}

echo "==> Envoi sur GitHub"
git push -q origin HEAD:main || {
  echo "❌ Le push a échoué (authentification ?). Essaie : gh auth login && gh auth setup-git"
  exit 1
}

# Vérification finale : rien en attente, et GitHub a exactement notre version
git fetch -q origin
if [ -z "$(git status --porcelain)" ] && [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ]; then
  echo "✅ Tout est sur GitHub : $(git log -1 --format='%h %s')"
  echo "   https://github.com/YIL2015/securite-tp"
else
  echo "❌ Quelque chose n'est pas parti. Détail :"
  git status --short --branch
  exit 1
fi
