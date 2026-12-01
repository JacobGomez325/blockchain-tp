#!/usr/bin/env bash
# Lab S2, défi (guide §10) — révoquer l'identité cliente « agent-compromis » de l'Org1 DANS LE CANAL.
# Lancé par « make s2-defi », après « make s2-piege » (c'est la préparation qui crée agent-compromis).
#
# L'idée : révoquer le certificat dans l'autorité de certification (AC) ne suffit pas. Les pairs et les
# ordonnanceurs ne consultent pas l'AC ; ils vérifient les identités avec la CONFIGURATION DU CANAL, qui contient
# pour chaque organisation ses AC racines et sa liste de révocation (CRL). Il faut donc mettre la CRL dans le canal.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"            # → lab-s2/
export FABRIC_LOGGING_SPEC=error
source ./env-org1.sh >/dev/null
TN="$(cd ../fabric-samples/test-network && pwd)"
O1="$TN/organizations/peerOrganizations/org1.example.com"
CAF="$TN/organizations/fabric-ca/org1/ca-cert.pem"
AGENT="$O1/users/agent-compromis@org1.example.com/msp"
[ -d "$AGENT" ] || { echo "ERREUR : agent-compromis absent. Lance d'abord : make s2-piege"; exit 1; }

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }
explique() { printf '\033[2m   %s\033[0m\n' "$*"; }
invoquer_comme() { # dossier_msp identifiant
  local e; e=$(printf '%s' "$2" | shasum -a 256 | cut -d' ' -f1)
  FABRIC_LOGGING_SPEC=info CORE_PEER_MSPCONFIGPATH="$1" peer chaincode invoke "${ORDONNANCEUR[@]}" -C etatcivil -n etatcivil \
    "${PAIR1[@]}" "${PAIR2[@]}" \
    -c "{\"function\":\"EnregistrerNaissance\",\"Args\":[\"$2\",\"Cotonou\",\"2026-11-20\",\"$e\"]}" \
    --waitForEvent 2>&1 | grep -oE "committed with status \([A-Z_]+\)|access denied[^-]*|Error: [^-]*" | head -1 || true
}
DEJA=0
mkdir -p defi && cd defi && rm -f ./*.pb ./*.json

etape "10.1 — Avant : l'identité compromise fonctionne"
explique "Le certificat d'agent-compromis a fuité : un attaquant peut écrire au nom de l'Org1."
echo "   $(invoquer_comme "$AGENT" "ACTE-2026-9$(date +%M%S)")"
explique "(Si c'est déjà « access denied », le défi a été fait lors d'un passage précédent : la suite le refait sans risque.)"

etape "10.2.1 — Révoquer dans l'AC de l'Org1 et produire la CRL"
explique "fabric-ca-client revoke marque le certificat révoqué ; --gencrl écrit la liste signée par l'AC."
export FABRIC_CA_CLIENT_HOME="$O1"
fabric-ca-client revoke -e agent-compromis -r keycompromise --caname ca-org1 --tls.certfiles "$CAF" 2>&1 \
  | grep -oE "Successfully revoked.*|already revoked|Error.*" | sed 's/^/   /' || true
explique "(« certificates: [] » = déjà révoqué lors d'un passage précédent : rien de nouveau.)"
fabric-ca-client gencrl --caname ca-org1 --tls.certfiles "$CAF" >/dev/null 2>&1
openssl crl -in "$O1/msp/crls/crl.pem" -noout -text >/dev/null 2>&1 \
  || { echo "ERREUR : la CRL produite est illisible ; on ne la pousse pas dans le canal."; exit 1; }
openssl crl -in "$O1/msp/crls/crl.pem" -noout -text | grep -E "Issuer|Serial Number" | sed 's/^ */   /'
explique "Série du certificat d'agent-compromis : $(openssl x509 -in "$AGENT/signcerts/cert.pem" -noout -serial | cut -d= -f2)"

etape "10.2.2 — Récupérer la configuration du canal et la décoder"
explique "La configuration est un bloc binaire (protobuf) ; configtxlator la traduit en JSON lisible."
peer channel fetch config config_block.pb -c etatcivil "${ORDONNANCEUR[@]}" 2>/dev/null
configtxlator proto_decode --input config_block.pb --type common.Block --output config_block.json
jq '.data.data[0].payload.data.config' config_block.json > config.json
echo "   config.json : $(wc -c < config.json | tr -d ' ') octets"

etape "10.2.3 — Ajouter la CRL au MSP de l'Org1"
explique "On ne modifie qu'une valeur : Org1MSP → revocation_list = [la CRL en base64]."
jq --arg crl "$(base64 -i "$O1/msp/crls/crl.pem")" \
  '.channel_group.groups.Application.groups.Org1MSP.values.MSP.value.config.revocation_list = [$crl]' \
  config.json > modified_config.json

etape "10.2.4 — Calculer la différence et l'emballer dans une enveloppe"
explique "compute_update ne garde que ce qui change ; l'enveloppe est le format d'une transaction de configuration."
configtxlator proto_encode --input config.json --type common.Config --output config.pb
configtxlator proto_encode --input modified_config.json --type common.Config --output modified_config.pb
if ! configtxlator compute_update --channel_id etatcivil --original config.pb --updated modified_config.pb \
     --output config_update.pb 2>/dev/null; then
  echo "   Aucune différence : cette CRL est déjà dans le canal (défi déjà fait). On passe à la vérification."
  DEJA=1
fi
if [ "$DEJA" = 0 ]; then
configtxlator proto_decode --input config_update.pb --type common.ConfigUpdate --output config_update.json
echo '{"payload":{"header":{"channel_header":{"channel_id":"etatcivil","type":2}},"data":{"config_update":'"$(cat config_update.json)"'}}}' \
  | jq . > config_update_in_envelope.json
configtxlator proto_encode --input config_update_in_envelope.json --type common.Envelope --output config_update_in_envelope.pb
echo "   config_update_in_envelope.pb prête"
fi

etape "10.2.5 — Qui doit signer ?"
explique "La valeur modifiée est protégée par sa mod_policy ; on lit cette politique dans la configuration."
echo "   mod_policy de Org1MSP/MSP : $(jq -r '.channel_group.groups.Application.groups.Org1MSP.values.MSP.mod_policy' config.json)"
echo "   règle Org1MSP/Admins      : $(jq -c '.channel_group.groups.Application.groups.Org1MSP.policies.Admins.policy.value.rule' config.json)"
explique "« n:1 » sur le rôle ADMIN de Org1MSP : UNE signature d'un administrateur de l'Org1 suffit."
explique "peer channel update signe au nom de l'identité courante (Admin@org1), puis soumet."
[ "$DEJA" = 1 ] || FABRIC_LOGGING_SPEC=info peer channel update -f config_update_in_envelope.pb -c etatcivil "${ORDONNANCEUR[@]}" 2>&1 \
  | grep -oE "Successfully submitted channel update|Error.*" | sed 's/^/   /' || true
sleep 3

etape "10.2.6 — Après : vérifier"
echo "   agent-compromis : $(invoquer_comme "$AGENT" "ACTE-2026-8$(date +%M%S)")"
echo "   journal du pair : $(docker logs --since 30s peer0.org1.example.com 2>&1 | grep -o 'The certificate has been revoked' | head -1)"
cd ..
echo "   autre identité de l'Org1 (./acte.sh) : $(FABRIC_LOGGING_SPEC=info ./acte.sh enregistrer 2>&1 | grep -oE 'status \(VALID\)|Error.*' | head -1)"
echo
echo "Attendu : agent-compromis refusé (access denied … certificate has been revoked), les autres acceptés."
echo "Les fichiers intermédiaires sont dans lab-s2/defi/ (ignoré par Git)."
