#!/usr/bin/env bash
# Lab S2 — applique le durcissement (durci.yaml) au réseau en marche, puis vérifie que le réseau fonctionne encore.
# Lancé par « make s2-durcir », depuis lab-s2/.
# Ce que corrige durci.yaml : CouchDB plus publié et nouveaux identifiants (faille 2), ports d'administration,
# d'opérations et des AC sur 127.0.0.1 seulement (faille 4), service d'opérations en TLS mutuel (faille 8).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."        # → lab-s2/

etape() { printf '\n\033[1;34m== %s ==\033[0m\n' "$*"; }

docker ps --format '{{.Names}}' | grep -q '^peer0.org1.example.com$' \
  || { echo "ERREUR : le réseau ne tourne pas. Lance d'abord : make s2-raft s2-chaincode"; exit 1; }

etape "1. Le fichier secret .env (identifiants CouchDB, jamais dans Git)"
if [ -f durcissement/.env ]; then
  echo "durcissement/.env existe déjà : on le garde (le changer après coup désynchroniserait pairs et CouchDB)."
else
  ( umask 077
    printf 'COUCHDB_UTILISATEUR=%s\nCOUCHDB_MDP=%s\n' "couch_etatcivil" "$(openssl rand -base64 18 | tr -d '/+=')" \
      > durcissement/.env )
  echo "durcissement/.env créé (droits 600). Le mot de passe n'est affiché nulle part."
fi

etape "2. Vérifier la syntaxe de la surcharge, sans rien changer"
( cd durcissement && ./appliquer.sh --voir >/dev/null ) && echo "durci.yaml : syntaxe et fusion OK"

etape "3. Appliquer (Docker recrée les conteneurs dont la configuration change)"
( cd durcissement && ./appliquer.sh ) | grep -vE "^\s*$"

etape "4. Attendre que les pairs reconstruisent leur état (45 s)"
sleep 45
for p in peer0.org1.example.com peer0.org2.example.com; do
  if [ "$(docker inspect -f '{{.State.Running}}' "$p")" != "true" ]; then
    echo "$p s'est arrêté (il a démarré avant que CouchDB ait créé le nouveau compte) : on le relance."
    docker start "$p" >/dev/null
    sleep 25
  fi
done

etape "5. Le réseau fonctionne-t-il encore ? (une correction qui casse le service n'en est pas une)"
r=$(./acte.sh enregistrer 2>&1)
echo "$r" | grep -E "ordonnanceur contacté|committed with status|Error" | sed 's/^.*\] //'
echo "$r" | grep -q "status (VALID)" && echo "OK : une transaction passe toujours." \
  || { echo "ÉCHEC : la transaction ne passe plus. Regarde : docker logs peer0.org1.example.com"; exit 1; }

etape "Ports publiés désormais"
docker ps --format 'table {{.Names}}\t{{.Ports}}' | grep -E "NAMES|orderer|peer0|couch|ca_"
echo
echo "Suite : make s2-preuves (vérifie chaque correction), puis make s2-supervision."
