#!/usr/bin/env bash
# Lab S2 — lit un acte et dit clairement pourquoi une lecture échoue. Lancé par « make s2-lire ID=… ».
# (acte.sh lire, fourni par le kit, cache le message d'erreur du pair ; ici on le lit.)
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"            # → lab-s2/
ID="${1:?Donne un identifiant : make s2-lire ID=ACTE-2026-0001}"
export FABRIC_LOGGING_SPEC=error
source ./env-org1.sh >/dev/null

docker inspect peer0.org1.example.com >/dev/null 2>&1 \
  || { echo "Le réseau ne tourne pas. Démarre-le : make s2-raft s2-chaincode"; exit 1; }

sortie=$(peer chaincode query -C etatcivil -n etatcivil -c "{\"Args\":[\"LireActe\",\"$ID\"]}" 2>&1)
code=$?
if [ $code -eq 0 ]; then
  echo "$sortie" | jq .
elif grep -q "n'existe pas" <<<"$sortie"; then
  echo "L'acte $ID n'existe pas (le chaincode répond « n'existe pas »)."
  echo "Un acte n'existe qu'après avoir été enregistré :  make s2-acte ID=$ID"
  echo "(Si tu l'as enregistré juste avant et qu'il y a eu un « timed out », attends 1 minute : en SmartBFT il peut être inscrit après un changement de vue.)"
  exit 1
elif grep -qE "chaincode .* not found|cannot get chaincode|chaincode definition" <<<"$sortie"; then
  echo "Le chaincode etatcivil n'est pas déployé sur ce réseau : make s2-chaincode"
  exit 1
else
  echo "Lecture impossible. Message du pair :"
  echo "$sortie" | tail -3 | cut -c1-300
  exit 1
fi
