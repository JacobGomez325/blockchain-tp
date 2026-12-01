#!/usr/bin/env bash
# Préparer un terminal macOS pour les labs (à SOURCER, pas à exécuter) :
#     source commun/env-mac.sh
# Ce que fait ce script :
#   - met en tête du PATH : bash 5 et coreutils de Homebrew, les binaires Fabric, gosec ;
#   - crée un raccourci « timeout » (macOS n'en a pas ; les scripts du lab en ont besoin)
#     dans .outils/, sans remplacer sed, date… du Mac ;
#   - active l'environnement Python du cours (.venv).

_racine="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"

mkdir -p "$_racine/.outils"
if [ ! -e "$_racine/.outils/timeout" ] && [ -x /opt/homebrew/bin/gtimeout ]; then
  ln -s /opt/homebrew/bin/gtimeout "$_racine/.outils/timeout"
fi

export PATH="$_racine/.outils:/opt/homebrew/bin:$_racine/fabric-samples/bin:$HOME/go/bin:$PATH"

if [ -f "$_racine/.venv/bin/activate" ]; then
  # shellcheck disable=SC1091
  source "$_racine/.venv/bin/activate"
else
  echo "ATTENTION : .venv absent. Créez-le : python3 -m venv .venv && .venv/bin/pip install -r commun/requirements-sr.txt"
fi

echo "Terminal prêt pour les labs (dossier : $_racine)"
command -v peer >/dev/null && echo "  Fabric : $(peer version 2>/dev/null | sed -n 's/^ Version: //p')" || echo "  Fabric : non installé (bash commun/installer-fabric.sh)"
command -v go >/dev/null && echo "  Go     : $(go version | awk '{print $3}')"
command -v gosec >/dev/null && echo "  gosec  : ok" || echo "  gosec  : absent (go install github.com/securego/gosec/v2/cmd/gosec@latest)"
echo "  bash   : $(bash --version | head -1 | awk '{print $4}')"
unset _racine
