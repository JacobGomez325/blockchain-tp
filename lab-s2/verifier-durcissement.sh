#!/usr/bin/env bash
# Lab S2 — vérifie, faille par faille, que chaque correction est en place. Lancé par « make s2-preuves ».
# Chaque ligne refait la commande qui DÉMONTRAIT la faille : après correction, elle doit échouer.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"            # → lab-s2/
export FABRIC_LOGGING_SPEC=error
source ./env-org1.sh >/dev/null

ok=0; ko=0
verdict() { # 0 = OK
  if [ "$1" -eq 0 ]; then printf '  \033[32mOK   \033[0m %s\n' "$2"; ok=$((ok+1))
  else printf '  \033[31mÉCHEC\033[0m %s\n' "$2"; ko=$((ko+1)); fi
}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

echo "Faille 1 — politique d'endossement"
peer lifecycle chaincode querycommitted -C etatcivil -n etatcivil --output json 2>/dev/null \
  | jq -r .validation_parameter | base64 -d > "$T/p.pb" 2>/dev/null
configtxlator proto_decode --input "$T/p.pb" --type protos.ApplicationPolicy --output "$T/p.json" 2>/dev/null
n=$(jq -r '.signature_policy.rule.n_out_of.n' "$T/p.json" 2>/dev/null || echo "?")
[ "$n" = "2" ]; verdict $? "règle « $n parmi 2 » (attendu 2 = AND ; si 1 : make s2-politique-and)"

echo "Faille 2 — CouchDB"
curl -s -m 3 http://admin:adminpw@localhost:5984/ >/dev/null 2>&1; [ $? -ne 0 ]
verdict $? "CouchDB de l'Org1 injoignable depuis la machine (port 5984)"
curl -s -m 3 http://admin:adminpw@localhost:7984/ >/dev/null 2>&1; [ $? -ne 0 ]
verdict $? "CouchDB de l'Org2 injoignable depuis la machine (port 7984)"

echo "Faille 4 — ports d'administration, d'opérations et des AC"
expose=$(docker ps --format '{{.Ports}}' | tr ',' '\n' | grep -E "0\.0\.0\.0:(7053|7055|7057|7059|944[3-8]|7054|8054|9054|1[789]054)->" || true)
[ -z "$expose" ]; verdict $? "aucun port d'administration publié sur 0.0.0.0${expose:+ (trouvés : $(echo $expose | tr -s ' \n' ' ' | sed 's/->[^ ]*//g'))}"

echo "Faille 8 — service d'opérations (on refait l'attaque : lire en HTTP, écrire /logspec)"
m=$(curl -s -m 3 http://localhost:9444/metrics 2>/dev/null || true); [[ "$m" != *"# HELP"* ]]
verdict $? "métriques du pair illisibles en HTTP clair"
code=$(curl -s -m 3 -o /dev/null -w "%{http_code}" -X PUT -d '{"spec":"info"}' http://localhost:9444/logspec 2>/dev/null || true)
[ "$code" != "204" ]; verdict $? "PUT /logspec refusé en HTTP (réponse : ${code:-aucune} ; 204 = accepté = faille)"
if [[ "$m" == *"# HELP"* ]]; then
  echo "  (le service est en HTTP clair : test du TLS mutuel sans objet ; make s2-durcir)"
else
curl -sk -m 3 https://localhost:9444/metrics -o /dev/null 2>/dev/null; [ $? -ne 0 ]
verdict $? "HTTPS sans certificat client refusé"
if [ -f securite/org1/client.crt ] && ! openssl verify -CAfile ../fabric-samples/test-network/organizations/fabric-ca/org1/ca-cert.pem securite/org1/client.crt >/dev/null 2>&1; then
  echo "  (certificat « supervision » d'un réseau précédent : make s2-supervision le refait)"
elif [ -f securite/org1/client.crt ]; then
  curl -s -m 3 --cacert securite/org1/ca.pem --cert securite/org1/client.crt --key securite/org1/client.key \
    --resolve peer0.org1.example.com:9444:127.0.0.1 https://peer0.org1.example.com:9444/metrics -o /dev/null
  verdict $? "métriques accordées AVEC le certificat « supervision » (après make s2-supervision)"
fi
fi

echo "Failles 5 et 6 — passerelle"
if lsof -iTCP:8080 -sTCP:LISTEN -nP >/dev/null 2>&1; then
  l=$(lsof -iTCP:8080 -sTCP:LISTEN -nP); [[ "$l" == *"127.0.0.1:8080"* ]]; verdict $? "la passerelle n'écoute que sur 127.0.0.1"
  curl -s -m 3 http://localhost:8080/sante >/dev/null 2>&1; [ $? -ne 0 ]; verdict $? "HTTP clair refusé"
  r=$(curl -sk -m 3 https://localhost:8080/acte/ACTE-2026-0001 || true); [[ "$r" == *"authentification requise"* ]]
  verdict $? "requête sans jeton refusée"
else
  echo "  (passerelle arrêtée : rien à vérifier ; make s2-passerelle pour la lancer sécurisée)"
fi

echo "Le réseau fonctionne toujours"
r=$(FABRIC_LOGGING_SPEC=info ./acte.sh enregistrer 2>&1); [[ "$r" == *"status (VALID)"* ]]; verdict $? "une transaction passe (./acte.sh enregistrer)"

echo; echo "Bilan : $ok OK, $ko ÉCHEC"
[ "$ko" -eq 0 ]
