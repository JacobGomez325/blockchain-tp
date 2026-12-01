#!/usr/bin/env bash
# Lab S2 — relance la passerelle de consultation correctement (failles 5 et 6). Lancé par « make s2-passerelle ».
#   Faille 5 : l'identité « passerelle » a un certificat de 48 h → nouvelle identité « passerelle-v2 » (1 an).
#   Faille 6 : HTTP, toutes interfaces, sans authentification → HTTPS, 127.0.0.1, jeton d'accès.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"            # → lab-s2/passerelle/
TN="$(cd ../../fabric-samples/test-network && pwd)"
O1="$TN/organizations/peerOrganizations/org1.example.com"
CAF="$TN/organizations/fabric-ca/org1/ca-cert.pem"
M="$O1/users/passerelle-v2@org1.example.com/msp"
export FABRIC_CA_CLIENT_HOME="$O1"            # le registraire de l'AC de l'Org1

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }

etape "1. Nouvelle identité passerelle-v2, délivrée par l'AC de l'Org1"
if [ -f "$M/signcerts/cert.pem" ]; then
  echo "passerelle-v2 existe déjà."
else
  secret="$(openssl rand -hex 16)"            # secret d'inscription : jamais affiché
  fabric-ca-client register --caname ca-org1 --id.name passerelle-v2 --id.secret "$secret" --id.type client \
    --id.maxenrollments 1 --tls.certfiles "$CAF" >/dev/null 2>&1 || echo "(déjà inscrite à l'AC)"
  fabric-ca-client enroll -u "https://passerelle-v2:${secret}@localhost:7054" --caname ca-org1 -M "$M" \
    --tls.certfiles "$CAF" >/dev/null 2>&1
  unset secret
  cp "$O1/msp/config.yaml" "$M/config.yaml"   # rôles (NodeOUs) de l'Org1
fi
openssl x509 -in "$M/signcerts/cert.pem" -noout -subject -enddate | sed 's/^/   /'

etape "2. Certificat HTTPS et jeton d'accès (droits 600, ignorés par Git)"
umask 077; mkdir -p tls
[ -f tls/cle.pem ] || openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 365 \
  -subj "/CN=localhost" -addext "subjectAltName=DNS:localhost,IP:127.0.0.1" \
  -keyout tls/cle.pem -out tls/cert.pem 2>/dev/null
[ -f jeton.txt ] || openssl rand -hex 24 > jeton.txt
echo "   tls/cert.pem, tls/cle.pem, jeton.txt prêts"

etape "3. Arrêter l'ancienne passerelle et relancer la bonne"
[ -f passerelle.pid ] && kill "$(cat passerelle.pid)" 2>/dev/null && sleep 1 || true
nohup python3 passerelle.py --hote 127.0.0.1 --port 8080 --identite "$M" \
  --tls tls/cert.pem tls/cle.pem --jeton jeton.txt >> passerelle.out 2>&1 &
echo $! > passerelle.pid
sleep 2

etape "4. Preuves"
lsof -iTCP:8080 -sTCP:LISTEN -nP | tail -1 | awk '{print "   écoute sur : " $9}'
curl -s -m 3 http://localhost:8080/sante >/dev/null && echo "   ÉCHEC : HTTP clair accepté" || echo "   OK : HTTP clair refusé"
echo "   /acte sans jeton : $(curl -sk -m 3 https://localhost:8080/acte/ACTE-2026-0001)"
echo "   /acte avec jeton : $(curl -sk -m 3 -H "Authorization: Bearer $(cat jeton.txt)" https://127.0.0.1:8080/acte/ACTE-2026-0001 | cut -c1-90)…"
echo "   (/sante reste ouvert sans jeton : c'est une simple page « je suis vivant », sans donnée)"
echo
echo "Utilisation : curl -sk -H \"Authorization: Bearer \$(cat lab-s2/passerelle/jeton.txt)\" https://127.0.0.1:8080/acte/<ID>"
