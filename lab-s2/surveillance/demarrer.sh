#!/usr/bin/env bash
# Lab S2 — démarre la supervision (Prometheus, blackbox exporter, Grafana). Lancé par « make s2-supervision ».
# prometheus.yml lit les services d'opérations en HTTPS avec un certificat client : il faut donc que le
# durcissement (TLS mutuel) soit appliqué AVANT, et que les identités « supervision » existent.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."        # → lab-s2/

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }

docker inspect peer0.org1.example.com --format '{{range .Config.Env}}{{println .}}{{end}}' 2>/dev/null \
  | grep -q "CORE_OPERATIONS_TLS_ENABLED=true" \
  || { echo "ERREUR : le service d'opérations n'est pas en TLS mutuel. Lance d'abord : make s2-durcir"; exit 1; }

etape "1. Identités « supervision » (un certificat client par AC)"
# Chaque « make s2-raft » crée de NOUVELLES autorités de certification : des certificats gardés d'un réseau
# précédent ne sont plus reconnus. On vérifie chacun contre l'AC actuelle, et on les refait si besoin.
CA_DIR="../fabric-samples/test-network/organizations/fabric-ca"
valides=1
for e in org1:org1 org2:org2 orderer:ordererOrg; do
  nom=${e%%:*}; ca=${e##*:}
  openssl verify -CAfile "$CA_DIR/$ca/ca-cert.pem" "securite/$nom/client.crt" >/dev/null 2>&1 || valides=0
done
REDEMARRER=0
if [ "$valides" = 1 ]; then
  echo "Déjà présentes dans lab-s2/securite/ et reconnues par les AC actuelles."
else
  echo "Absentes, ou délivrées par les AC d'un réseau précédent : on les refait."
  rm -rf securite/org1 securite/org2 securite/orderer
  bash securite/inscrire-supervision.sh
  REDEMARRER=1
fi

etape "2. Mot de passe Grafana (fichier .grafana-mdp, droits 600, jamais affiché)"
( umask 077; [ -f surveillance/.grafana-mdp ] || openssl rand -base64 12 | tr -d '/+=' > surveillance/.grafana-mdp )
echo "Il est dans lab-s2/surveillance/.grafana-mdp (compte : admin). Pour le lire : cat lab-s2/surveillance/.grafana-mdp"

etape "3. Démarrer les trois conteneurs"
( cd surveillance && GRAFANA_MDP="$(cat .grafana-mdp)" docker compose up -d 2>&1 | grep -E "Started|Running|Error" || true )
if [ "$REDEMARRER" = 1 ] && docker ps --format '{{.Names}}' | grep -q '^prometheus$'; then
  docker restart prometheus >/dev/null && echo "Prometheus redémarré pour lire les nouveaux certificats."
fi

etape "4. Attendre le premier relevé (20 s), puis l'état des cibles"
sleep 20
curl -s http://localhost:9090/api/v1/targets \
  | jq -r '.data.activeTargets[] | "  \(.health|ascii_upcase)\t\(.labels.job)\t\(.labels.instance)"' | sort -k2
echo
echo "orderer4 « DOWN » est normal en Raft (il est arrêté). Tout le reste doit être UP."
echo "Prometheus : http://localhost:9090   ·   Grafana : http://localhost:3000 (admin)"
