#!/usr/bin/env bash
# Lab S2 — qui est le leader des ordonnanceurs ? Lancé par « make s2-leader ».
# Raft et SmartBFT n'écrivent pas la même chose dans leurs journaux :
#   Raft      → « Raft leader changed: 0 -> 3 … node=1 »  (le nœud 3 est leader)
#   SmartBFT  → « Changing to leader role, current view: 0, current leader: 1 »
# (reseau.sh leader, fourni par le kit, ne connaît que Raft.)
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"            # → lab-s2/

docker inspect orderer.example.com >/dev/null 2>&1 \
  || { echo "Le réseau ne tourne pas. Démarre-le : make s2-raft (ou make s2-bft)"; exit 1; }

logs=$(docker logs orderer.example.com 2>&1)
if grep -q "consensus.smartbft" <<<"$logs"; then
  echo "Réseau SmartBFT : le leader change à chaque « vue » (view). Dernier rôle pris par chaque ordonnanceur :"
  for o in orderer orderer2 orderer3 orderer4; do
    ligne=$(docker logs "$o.example.com" 2>&1 | grep "ChangeRole" | tail -1 \
            | sed -E 's/.*(Changing to (leader|follower) role, current view: [0-9]+, current leader: [0-9]+).*/\1/')
    printf '  %-9s %s\n' "$o" "${ligne:-(arrêté ou pas encore de rôle)}"
  done
  echo
  echo "Numéros de nœud : 1 = orderer, 2 = orderer2, 3 = orderer3, 4 = orderer4."
elif grep -q "etcdraft" <<<"$logs"; then
  echo "Réseau Raft : dernier changement de leader vu par chaque ordonnanceur :"
  ./reseau.sh leader || true
  echo
  echo "Lecture : « Raft leader changed: 0 -> 3 … node=1 » = le nœud 1 voit que le nœud 3 est leader."
  echo "Numéros de nœud : 1 = orderer, 2 = orderer2, 3 = orderer3."
else
  echo "Impossible de déterminer le consensus : les journaux d'orderer.example.com n'en parlent pas encore."
  exit 1
fi
