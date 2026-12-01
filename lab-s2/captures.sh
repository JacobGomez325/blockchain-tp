#!/usr/bin/env bash
# Lab S2 — déclenche les deux alertes puis photographie Prometheus et Grafana.
#   make s2-alertes   → bash captures.sh --sans-photo   (déclenche et vérifie seulement)
#   make s2-captures  → bash captures.sh                (déclenche, vérifie, photographie dans captures/)
#   DOSSIER=/autre/dossier bash captures.sh             (photos ailleurs, pour ne pas écraser celles du rapport)
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"            # → lab-s2/
PHOTO=1; [ "${1:-}" = "--sans-photo" ] && PHOTO=0
DOSSIER="${DOSSIER:-$PWD/captures}"
CHROME="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }
photo() { # url fichier largeur hauteur budget_ms
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --window-size="$3,$4" \
    --virtual-time-budget="$5" --screenshot="$2" "$1" 2>/dev/null
  echo "   photo : $2"
}

curl -s -m 3 http://localhost:9090/-/ready >/dev/null \
  || { echo "ERREUR : Prometheus ne répond pas. Lance d'abord : make s2-supervision"; exit 1; }

etape "1. Panne n° 1 : arrêter un ordonnanceur ($(date +%T))"
docker stop orderer2.example.com >/dev/null && echo "   orderer2 arrêté → alerte OrdonnanceurInjoignable dans ~30 s"

etape "2. Panne n° 2 : 6 appels AnnulerActe au nom de l'Org1 (réservée à l'Org2) ($(date +%T))"
( export FABRIC_LOGGING_SPEC=error; source ./env-org1.sh >/dev/null
  for i in 1 2 3 4 5 6; do
    peer chaincode invoke "${ORDONNANCEUR[@]}" -C etatcivil -n etatcivil "${PAIR1[@]}" \
      -c '{"function":"AnnulerActe","Args":["ACTE-2026-0001","essai"]}' 2>&1 | grep -o 'accès refusé[^"]*' | head -1 || true
  done | sort | uniq -c | sed 's/^/   /' ) || true
echo "   → 6 refus d'endossement : alerte EchecsDEndossement (plus de 3 en 5 min). Rien n'est modifié dans le registre."

etape "3. Attendre que les alertes passent FIRING (jusqu'à 2 min)"
for i in $(seq 1 12); do
  n=$(curl -s http://localhost:9090/api/v1/alerts | jq '[.data.alerts[] | select(.state=="firing")] | length')
  echo "   $(date +%T) : $n alerte(s) FIRING"
  [ "$n" -ge 2 ] && break
  sleep 10
done
curl -s http://localhost:9090/api/v1/alerts \
  | jq -r '.data.alerts[] | "   \(.labels.alertname) : \(.state) (\(.labels.instance))"'

if [ "$PHOTO" = 1 ]; then
  mkdir -p "$DOSSIER"
  etape "4. Photos de Prometheus (pas de mot de passe : capture directe)"
  photo "http://localhost:9090/alerts?state=firing" "$DOSSIER/prometheus-alertes.png" 1400 1100 8000
  photo "http://localhost:9090/targets"             "$DOSSIER/prometheus-cibles.png"  1400 900  8000

  etape "5. Photo de Grafana : ouvrir en lecture seule ~20 s, photographier, refermer"
  ( cd surveillance
    GRAFANA_MDP="$(cat .grafana-mdp)" docker compose -f docker-compose.yaml -f grafana-anonyme-temporaire.yaml \
      up -d grafana 2>&1 | grep -E "Started|Error" | sed 's/^/   /'
    sleep 12 )
  photo "http://localhost:3000/d/lab-s2-etatcivil?orgId=1&from=now-45m&to=now&kiosk" \
        "$DOSSIER/grafana-tableau.png" 1600 1400 15000
  ( cd surveillance && GRAFANA_MDP="$(cat .grafana-mdp)" docker compose up -d grafana 2>&1 \
      | grep -E "Started|Error" | sed 's/^/   /' )
  sleep 6
  code=$(curl -s -o /dev/null -w "%{http_code}" http://localhost:3000/api/dashboards/uid/lab-s2-etatcivil)
  if [ "$code" = "401" ]; then echo "   OK : accès anonyme refermé (HTTP $code sans connexion)"
  else echo "   ATTENTION : Grafana répond HTTP $code sans connexion : relance « make s2-supervision »"; fi
fi

etape "6. Remettre le réseau en état"
docker start orderer2.example.com >/dev/null && echo "   orderer2 relancé ; les alertes retombent d'elles-mêmes."
[ "$PHOTO" = 1 ] && echo "Ouvre les images et vérifie ce qu'elles montrent avant de les utiliser : $DOSSIER" || true
