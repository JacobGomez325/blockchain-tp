# Mon guide des labs S1 · S2 · S3 — sécurité de la blockchain

**Pour :** GOMEZ Jacob, parcours SI/SRC, travail en solo · **Mis à jour :** 1ᵉʳ décembre 2026
**Dépôt :** https://github.com/JacobGomez325/blockchain-tp

Ce guide explique, depuis le début, ce que chaque lab demande, ce qui a été fait, comment le refaire et le vérifier toi-même, et ce qu'il faut comprendre pour en parler à l'enseignant. Les guides officiels (`Guide_Lab_S1…pdf`, etc.) restent la référence ; ce document les complète avec les particularités de ton Mac.

---

## Sommaire

1. [Le point : fait / reste à faire](#1-le-point--fait--reste-à-faire)
2. [Les idées de base, en 5 minutes](#2-les-idées-de-base-en-5-minutes)
3. [Préparer ton Mac (une fois)](#3-préparer-ton-mac-une-fois)
4. [Lab S1 — attaques de consensus en simulation](#4-lab-s1--attaques-de-consensus-en-simulation)
5. [Lab S2 — déployer, éprouver, chasser, durcir un réseau Fabric](#5-lab-s2--déployer-éprouver-chasser-durcir-un-réseau-fabric)
6. [Lab S3 — auditer un chaincode et vérifier un journal transparent](#6-lab-s3--auditer-un-chaincode-et-vérifier-un-journal-transparent)
7. [Git : enregistrer et pousser ton travail](#7-git--enregistrer-et-pousser-ton-travail)
8. [Dépannage](#8-dépannage)
9. [Questions probables de l'enseignant](#9-questions-probables-de-lenseignant)
10. [Petit glossaire](#10-petit-glossaire)

---

## 1. Le point : fait / reste à faire

### Ce qui est fait

| Lab | Palier atteint | Résultat vérifiable | Livrables (fichiers à rendre) |
|---|---|---|---|
| **S1** | Défi (plafond 20/20) | `pytest` : 18/18 tests | `lab-s1/simulateur.py`, `lab-s1/lab-s1.ipynb` (exécuté, 4 graphiques, réponses Q1-Q8), `lab-s1/analyse-s1.pdf` |
| **S2** partie 1 | — | 10 expériences réelles, heures et messages exacts | `lab-s2/fiche-observations.md` |
| **S2** partie 2 | Défi (plafond 20/20) | 8 failles prouvées et corrigées, 2 alertes déclenchées, révocation dans le canal | `lab-s2/modele-rapport-audit.md` (avec captures), `lab-s2/durcissement/durci.yaml`, `lab-s2/captures/` |
| **S3** | Défi (plafond 20/20) | Go : 14/14 tests ; Python : 10/10 ; semgrep : 6 alertes sur l'origine, 0 sur le corrigé | `lab-s3/chaincode/` (corrigé + `audit_test.go`), `lab-s3/tableau-defauts.md`, `lab-s3/journal/verifier.py`, `lab-s3/regles-semgrep/defi.yaml` |

Rappel du barème (identique pour les trois labs) : le palier fixe le **plafond** (socle 12, approfondissement 16, défi 20) ; la **qualité de l'analyse** fixe la note dans ce plafond. Autrement dit : il faut savoir expliquer ce qui a été fait. C'est l'objet des sections 4 à 6 et 9.

### Ce qui reste — à toi

| # | À faire | Pourquoi | Comment |
|---|---|---|---|
| 1 | **Relire et t'approprier chaque livrable** | L'enseignant évalue la compréhension ; tu dois pouvoir défendre chaque chiffre et chaque correction. | Sections 4 à 6, puis la section 9 (questions probables). |
| 2 | **Vérifier la visibilité du dépôt GitHub** | Il contient les guides PDF du cours et le support ; s'il est public, tu les diffuses. | GitHub › le dépôt › Settings › General › Danger Zone › Change visibility › Private. Ou demande-moi de retirer les PDF. |
| 3 | **Choisir l'adresse e-mail des commits** | Les commits portent `jacob@thecreativemind.io` (ton adresse Git globale, a priori professionnelle). | Si tu préfères ton adresse perso : `git config user.email "ton@perso"` dans le dossier, puis réécrire les commits (je peux le faire). |
| 4 | **Demander à l'enseignant le format de remise** | Le guide parle d'archive ou de dépôt Git ; S2 partie 2 se fait normalement en équipe de deux binômes. | Signale que tu es seul (rôles rouge et bleu tenus successivement, c'est écrit dans le rapport) et que tu as travaillé en Option A sur macOS. |
| 5 | **Avant la séance, refaire une fois les commandes** de la section 3 et lancer les tests | Pour ne pas découvrir un problème le jour J. | Section 3, puis « vérifier » de chaque lab. |
| 6 | (facultatif) Regénérer le PDF S1 si tu modifies `analyse-s1.md` | Le PDF ne se met pas à jour tout seul. | Section 4.6. |

### Ce qui n'est PAS dans le dépôt (exprès)

- `fabric-samples/` (3 Go, se réinstalle avec `commun/installer-fabric.sh`) et `.venv/` (se recrée avec `pip`).
- Tous les secrets : `lab-s2/durcissement/.env` (mot de passe CouchDB), `lab-s2/surveillance/.grafana-mdp`, `lab-s2/passerelle/jeton.txt` et `tls/`, `lab-s2/securite/*/` (certificats de supervision), `lab-s2/defi/`.
- `lab-s2/config-reseau/` : le dépôt piégé de « l'équipe précédente », qui contient une clé privée d'administrateur. Il ne doit jamais être poussé.
- Les dossiers `vendor/` (dépendances Go téléchargées).

Le réseau Fabric a été **arrêté** en fin de travail (`./reseau.sh bas`) : ses certificats, son registre et les identités créées au défi n'existent plus. Tout ce qu'il fallait garder (sorties, heures, captures) est dans les rapports.

---

## 2. Les idées de base, en 5 minutes

**Un registre (blockchain)** : une liste de blocs, chacun contenant des transactions et l'empreinte (hash) du bloc précédent. Modifier un ancien bloc change son empreinte, donc casse la chaîne : la falsification se voit.

**Le consensus** : la règle par laquelle des machines qui ne se font pas forcément confiance se mettent d'accord sur le bloc suivant. Deux grandes familles, et c'est **le fil rouge des trois labs** :

| | Registre **ouvert** (type Bitcoin, preuve de travail) | Registre **d'organisations** (Hyperledger Fabric) |
|---|---|---|
| Qui produit les blocs | N'importe qui, en concurrence | Un service d'ordonnancement (Raft ou SmartBFT), avec un leader |
| Identités | Anonymes, gratuites | Certificats délivrés par l'autorité de certification (AC) de chaque organisation |
| Forks | Possibles (deux blocs trouvés en même temps) | Aucun, tant que les hypothèses tiennent |
| Finalité | **Probabiliste** : on attend z confirmations, le risque baisse sans jamais s'annuler | **Immédiate** : un bloc livré est définitif |
| Ce qui se passe en cas de panne | Continue (mais risque de forks) | S'arrête s'il n'y a plus de quorum (choix de la sûreté) |

**Raft** tolère des **pannes** (un nœud qui s'arrête) : il faut une majorité, donc `n = 2f + 1` (3 nœuds pour 1 panne, 5 pour 2).
**SmartBFT / PBFT** tolère des nœuds **malhonnêtes** (« byzantins », qui mentent) : il faut `n = 3f + 1` (4 nœuds pour 1, 7 pour 2). Raison : deux quorums doivent toujours avoir au moins un honnête en commun (« intersection des quorums »).

**Hyperledger Fabric, en une phrase par pièce** :
- **Pair** (peer) : garde une copie du registre et de l'**état** (la base CouchDB : la valeur actuelle de chaque clé), et exécute le **chaincode** (le contrat intelligent, ici en Go).
- **Endossement** : un client envoie sa transaction à des pairs, qui l'exécutent et la signent. La **politique d'endossement** dit qui doit signer (ex. `AND(Org1, Org2)` : les deux organisations).
- **Ordonnanceurs** (orderers) : mettent les transactions endossées en ordre et fabriquent les blocs (Raft ou SmartBFT).
- **Validation** : chaque pair revérifie les signatures et que les données lues n'ont pas changé entre-temps (contrôle **MVCC**), puis applique le bloc.
- **MSP / AC** : chaque organisation a son autorité de certification ; le canal contient la liste des AC acceptées et des certificats révoqués (**CRL**).
- **Canal** : un registre partagé par un groupe d'organisations, ici `etatcivil`.

**Le cas d'usage des labs** : un consortium d'état civil. L'Org1 (service d'état civil) enregistre les naissances ; l'Org2 (organisme régional) peut annuler un acte frauduleux. Le registre ne doit contenir **aucune donnée personnelle** en clair.

---

## 3. Préparer ton Mac (une fois)

Tout ceci est **déjà fait** sur ton Mac. Cette section sert si tu repars de zéro (nouveau Mac, dépôt recloné).

### 3.1 Les outils

```bash
# Homebrew doit être installé (https://brew.sh)
brew install go bash coreutils jq git
go install github.com/securego/gosec/v2/cmd/gosec@latest
# Docker Desktop : Settings › Resources › au moins 8 Go de mémoire, 4 processeurs
```

Pourquoi `bash` et `coreutils` ? Les scripts du kit sont écrits pour Linux : ils ont besoin de bash 4 ou plus (`declare -A`) et de la commande `timeout`, absents de macOS.

### 3.2 Récupérer le projet et l'environnement Python

```bash
git clone git@github-perso:JacobGomez325/blockchain-tp.git
cd blockchain-tp
python3 -m venv .venv
.venv/bin/pip install -r commun/requirements-sr.txt
bash commun/installer-fabric.sh        # S2 seulement : 15-30 min, ~3 Go
```

### 3.3 À chaque nouveau terminal

```bash
cd ~/Desktop/labs-perso/projet-jacob-blockchain     # ton dossier
source commun/env-mac.sh
```

Ce script (ajouté pour ton Mac) affiche :
```
Terminal prêt pour les labs (dossier : …)
  Fabric : v3.1.5
  Go     : go1.27.4
  gosec  : ok
  bash   : 5.3.20(1)-release
```
Il met les bons outils en tête du `PATH`, crée un raccourci `timeout` et active le `.venv` (ton invite commence alors par `(.venv)`).

### 3.4 Vérifier l'environnement

```bash
bash commun/verifier-env.sh sr
```
Attendu : tout en `OK`, **sauf une ligne `ÉCHEC Mémoire 0 Go`**. C'est un faux problème : le script lit la mémoire à la façon de Linux (`/proc/meminfo`), qui n'existe pas sur Mac. Docker a bien 12 Go.

### 3.5 Deux pièges macOS déjà rencontrés

- **`operation not permitted: ./reseau.sh`** : le kit est arrivé par WhatsApp, et macOS a marqué ses fichiers « en quarantaine ». Remède : `xattr -dr com.apple.quarantine lab-s2` (déjà fait), ou lancer `bash reseau.sh` au lieu de `./reseau.sh`.
- **`declare: -A: invalid option`** ou **`timeout: command not found`** : tu n'as pas fait `source commun/env-mac.sh` dans ce terminal.

---

## 4. Lab S1 — attaques de consensus en simulation

**But** : mesurer par simulation ce que dit le cours sur la sûreté des deux familles de consensus. Pas de réseau Fabric, seulement Python.

### 4.1 Les fichiers

| Fichier | Rôle |
|---|---|
| `lab-s1/simulateur.py` | **À compléter** (fait) : 7 fonctions. |
| `lab-s1/pbft.py` | Fourni : un mini-simulateur PBFT (quorum, leader qui ment). |
| `lab-s1/test_simulateur.py` | Fourni : 18 tests qui vérifient tes fonctions. |
| `lab-s1/lab-s1.ipynb` | **Ton rendu** : exécute tout, trace les graphiques, contient tes réponses. |
| `lab-s1/analyse-s1.md` / `.pdf` | **Ton rendu** : la page d'analyse (le PDF est ce qu'on rend). |
| `lab-s1/figures/` | Les 4 graphiques extraits du notebook. |

### 4.2 Lancer les tests

```bash
source commun/env-mac.sh
cd lab-s1
python -m pytest -q                       # tout : 18 passed
python -m pytest -q -m socle              # 14 passed, 4 deselected
python -m pytest -q -m approfondissement  # 3 passed
python -m pytest -q -m defi               # 1 passed
python -m pytest -q -k nakamoto           # une seule fonction
python -m pytest -v                       # le détail, test par test
```
`-q` = sortie courte ; `-m` = ne lance que les tests d'un palier ; `-k` = filtre par nom ; `-v` = verbeux.

### 4.3 Ouvrir et ré-exécuter le notebook

```bash
cd lab-s1
jupyter lab            # ouvre http://localhost:8888 dans le navigateur
```
Dans Jupyter : ouvre `lab-s1.ipynb`, puis menu **Kernel › Restart Kernel and Run All Cells**. Compte environ 45 secondes (certaines cellules font des centaines de milliers de tirages). Pour arrêter Jupyter : `Ctrl+C` deux fois dans le terminal.

Sans navigateur, la même chose en une commande :
```bash
jupyter nbconvert --to notebook --execute --inplace lab-s1.ipynb
```

### 4.4 Les 7 fonctions, expliquées simplement

**Socle A — les forks (`approx_forks`)**
Un bloc met `d` secondes à se propager ; un bloc est trouvé en moyenne toutes les `T` secondes. Si quelqu'un d'autre trouve un bloc pendant ces `d` secondes, il ne connaît pas encore le précédent : fork. Le temps entre deux blocs suit une loi exponentielle, d'où `P(fork) = 1 − e^(−d/T)`. En code : `return 1 - math.exp(-d / T)`.
Mesure clé : `d = 10 s, T = 60 s` → **0,154** (formule) contre 0,147 (simulation). L'écart vient du fait qu'un producteur qui trouve deux blocs d'affilée ne fait pas de fork avec lui-même (facteur `1 − 1/20` avec 20 producteurs).

**Socle B — réécrire l'historique (`nakamoto`, `simuler_course`)**
Un attaquant a une part `q` de la puissance de calcul. Une transaction a reçu `z` confirmations. Il mine en secret une branche concurrente et réussit si elle devient plus longue.
- `nakamoto(q, z)` : la formule du papier Bitcoin (2008). Pendant les z confirmations, l'attaquant a avancé de k blocs (loi de Poisson) ; on somme les cas. Elle est **approximative**.
- `simuler_course(q, z)` : on joue la course 20 000 fois avec un générateur aléatoire à graine fixe (résultats reproductibles). Phase 1 : on tire des blocs jusqu'à ce que les honnêtes en aient z (l'attaquant mine aussi). Phase 2 : marche aléatoire du retard, jusqu'à 0 (succès) ou `abandon` = 60 (échec).
- Résultat important : pour `q = 0,25, z = 6`, Nakamoto dit **0,0499**, la simulation **0,0693**, la valeur exacte (Rosenfeld) **0,0687**. La formule de Nakamoto **sous-estime** le risque.

**Socle C — PBFT (`chercher_forks`)**
On essaie **toutes** les façons dont un leader menteur peut envoyer le bloc A à certains honnêtes et B aux autres (`itertools.product("AB", repeat=…)`), et on compte les forks.
Résultat : aucun fork tant que le nombre de menteurs ≤ f ; des forks dès qu'il le dépasse. `(4 nœuds, 2 menteurs)` → 2 forks sur 4 essais. Et 6 nœuds ne tolèrent qu'un menteur, comme 4.

**Approfondissement — rétention de blocs (`simuler_retention`)**
Un mineur garde ses blocs secrets et les publie au bon moment pour faire perdre leur travail aux honnêtes (« selfish mining », Eyal et Sirer 2014). C'est une petite machine à états (avance secrète 0, 1, 2, ≥ 3, égalité), codée ligne par ligne d'après le tableau du guide (§5.2). Au-delà du seuil `(1 − γ)/(3 − 2γ)` (1/3 si γ = 0), tricher rapporte plus que d'être honnête.

**Défi — Sybil et éclipse (`est_eclipsee`, `proba_eclipse_theorique`)**
Un attaquant crée des milliers d'identités gratuites (Sybil) pour qu'un nœud victime ne soit connecté qu'à lui (éclipse).
- `est_eclipsee` : vrai si tous les voisins sortants de la victime sont Sybil.
- `proba_eclipse_theorique` : tirage sans remise, `C(k, s) / C(n − 1 + k, s)`, et 0 si `k < s`.
- Résultat : 200 Sybil, 8 connexions → 0,168 théorique, 0,155 mesuré ; **2 « ancres » (pairs connus) → 0**. Dans Fabric, une identité est un certificat délivré par une AC membre : impossible d'en fabriquer, l'attaque Sybil tombe.

### 4.5 Ce qui a été rendu dans le notebook

- La cellule A (graphique des forks) et la cellule B (graphique log de la réécriture, avec les points de simulation) ont été complétées.
- Un graphique a été ajouté au défi (probabilité d'éclipse en fonction de k, simulation + théorie + ancres).
- Les 8 questions ont une réponse qui compare **à chaque fois** registre ouvert et registre d'organisations, et cite les mesures (c'est ce que le barème demande).

### 4.6 Regénérer le PDF d'analyse (si tu modifies le .md)

Il n'y a pas d'outil de conversion installé ; on passe par Chrome :
```bash
source commun/env-mac.sh
cd lab-s1
python -m pip install -q markdown
python -c "import markdown;b=markdown.markdown(open('analyse-s1.md').read(),extensions=['tables']);open('/tmp/a.html','w').write('<meta charset=utf-8><style>body{font:8.6pt Helvetica}table{border-collapse:collapse}td,th{border:1px solid #aaa;padding:1px 5px}</style>'+b)"
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --no-pdf-header-footer --print-to-pdf="$PWD/analyse-s1.pdf" file:///tmp/a.html
```
Vérifie qu'il tient sur **une page**.

---

## 5. Lab S2 — déployer, éprouver, chasser, durcir un réseau Fabric

**But** : sur un vrai réseau Hyperledger Fabric 3.1 (une dizaine de conteneurs Docker), (1) mesurer ce que Raft et SmartBFT tolèrent, (2) auditer un réseau volontairement mal configuré, le réparer et le superviser.

### 5.1 Les commandes de base

Toujours depuis `lab-s2/`, après `source ../commun/env-mac.sh` (ou `source commun/env-mac.sh` depuis la racine) :

| Commande | Effet |
|---|---|
| `./reseau.sh raft` | Démarre le réseau Raft (3 ordonnanceurs) et crée le canal `etatcivil` (~1 min sur ton Mac) |
| `./reseau.sh bft` | Même chose en SmartBFT (4 ordonnanceurs) |
| `./reseau.sh chaincode` | Déploie le chaincode (politique AND par défaut) |
| `./reseau.sh etat` | Hauteur de la chaîne vue par chaque ordonnanceur + conteneurs |
| `./reseau.sh leader` | Qui est le leader Raft (d'après les journaux) |
| `./reseau.sh bas` | **Arrête et efface tout** |
| `./acte.sh enregistrer ACTE-2026-0001` | L'Org1 enregistre une naissance (`VALID` = inscrite) |
| `./acte.sh lire ACTE-2026-0001` | Lit l'acte sur le pair de l'Org1 |
| `docker stop orderer3.example.com` / `docker start …` | Simuler une panne / relancer |
| `docker network disconnect fabric_test orderer3.example.com` | Isoler un nœud sans l'arrêter |
| `docker logs orderer.example.com 2>&1 \| grep "leader changed"` | Lire les journaux d'un conteneur |

Lance toujours `./reseau.sh …` (avec `./`). Écrit `bash reseau.sh raft`, le script se rappelle lui-même sans chemin et finit par `reseau.sh: command not found` : sans gravité, le réseau est bien créé ; relance `./reseau.sh etat`.

### 5.2 Partie 1 — ce qu'on a mesuré (fiche `fiche-observations.md`)

**Raft, 3 nœuds** (tolère 1 panne) :
1. Réseau normal : transaction `VALID` en ~2 s ; leader = orderer3.
2. On arrête le leader → la transaction suivante échoue tout de suite (`SERVICE_UNAVAILABLE -- EOF`) : l'ordonnanceur contacté transmettait au leader disparu.
3. **≈ 8,5 s** plus tard, un nouveau leader est élu (`Raft leader changed: 0 -> 1`) ; l'élection elle-même ne prend que 5 ms, le reste est l'attente du délai d'élection.
4. On arrête un deuxième nœud (1 sur 3, plus de majorité) : deux messages possibles, **tous deux observés** :
   - `timed out waiting for txid` : l'ancien leader a accepté la transaction sans savoir qu'il avait perdu sa majorité → **sort inconnu** ;
   - `SERVICE_UNAVAILABLE -- no Raft leader` : refus immédiat.
5. Les **lectures** fonctionnent toujours (elles ne passent que par le pair).
6. Relance : leader élu après 7 s, transaction `VALID` après 12 s. L'acte « timed out » **n'existe pas** (jamais validé par une majorité, abandonné).

**SmartBFT, 4 nœuds** (tolère 1 faute byzantine) :
7. 1 nœud arrêté : tout passe (3 sur 4 suffisent).
8. 2 nœuds arrêtés : `timed out` (un nœud BFT ne sait pas si les autres sont en panne ou lents, il ne refuse pas). Retour à la normale ~63 s après la relance (changement de vue, `viewChange` dans les journaux). Et cette fois l'acte « timed out » **existe** : il était en attente et a été inscrit au retour du quorum.
9. 1 nœud isolé du réseau : rien ne bloque ; il prend du retard puis rattrape (même hauteur 12) à la reconnexion.

**La leçon à retenir** : un `timeout` n'est pas un échec, c'est un résultat **inconnu**. Un client correct relit l'acte avant de le resoumettre, et le contrat refuse les doublons d'identifiant.

### 5.3 Partie 2 — le réseau piégé, pas à pas

**Préparer** (ne lis pas `preparer-partie2.sh` avant la chasse, le guide dit que c'est tricher) :
```bash
./reseau.sh raft && ./reseau.sh chaincode
./preparer-partie2.sh          # « Réseau piégé prêt. Bonne chasse. »
```

**La chasse : 5 questions, 5 commandes** (guide §7.2). Pour chaque faille trouvée, le rapport donne : constat, preuve (commande + résultat + heure), risque (STRIDE, probabilité, impact), détection, correction et preuve de correction.

| # | Faille | La commande qui la révèle |
|---|---|---|
| 1 | Politique d'endossement **OR** (une seule organisation suffit) | `peer lifecycle chaincode querycommitted … --output json \| jq -r .validation_parameter \| base64 -d > p.pb` puis `configtxlator proto_decode --input p.pb --type protos.ApplicationPolicy --output p.json` → `"n":1` |
| 2 | **CouchDB** ouverte à tous avec `admin/adminpw` | `docker ps` (0.0.0.0:5984) puis `curl http://admin:adminpw@localhost:5984/_all_dbs` |
| 3 | **Clé privée de l'admin Org1 dans l'historique Git** | `cd config-reseau && git log --stat` puis `git show 6a99c63:secrets/admin-org1/cle-privee.pem` |
| 4 | Ports d'**administration, d'opérations et des AC** exposés | `docker ps --format 'table {{.Names}}\t{{.Ports}}'` (0.0.0.0:7053, 9443…) |
| 5 | Certificat de la passerelle valable **48 h** | la boucle `openssl x509 -enddate` du guide §7.2 q.4, puis `-checkend` |
| 6 | **Passerelle** HTTP, toutes interfaces, sans authentification | `lsof -iTCP:8080 -sTCP:LISTEN` (`*:8080`) puis `curl http://localhost:8080/acte/…` |
| 7 | **Identité admin partagée** (Amina et Kossi = même clé) | comparer les clés publiques : `openssl x509 -in cert.pem -noout -pubkey \| openssl sha256` |
| 8 | Service d'opérations en clair, **`/logspec` modifiable** | `curl -X PUT -d '{"spec":"fatal"}' http://localhost:9444/logspec` → HTTP 204 (journaux rendus muets !) |

Note sur la macOS : `configtxlator … | jq` échoue (`open /dev/stdout: permission denied`) ; utiliser `--output fichier.json` puis `jq` sur le fichier.

**Corriger** :
- Failles 2, 4, 8 → le fichier **`durcissement/durci.yaml`** (une « surcharge » Docker Compose qui s'ajoute aux fichiers du réseau de test sans les modifier) :
  - `ports: !override` : ports de service publics, administration/opérations/AC sur `127.0.0.1` seulement ;
  - `ports: !reset []` sur CouchDB : plus aucun port publié ;
  - identifiants CouchDB lus dans `durcissement/.env` (jamais dans Git) ;
  - TLS mutuel sur les services d'opérations (`*_OPERATIONS_TLS_*`, `CLIENTAUTHREQUIRED=true`).
  ```bash
  cd durcissement
  umask 077
  printf 'COUCHDB_UTILISATEUR=%s\nCOUCHDB_MDP=%s\n' couch_etatcivil "$(openssl rand -base64 18 | tr -d '/+=')" > .env
  ./appliquer.sh --voir > /dev/null && echo "syntaxe OK"
  ./appliquer.sh
  sleep 45; docker ps -a | grep peer0      # si un pair est « Exited » : docker start peer0.org1.example.com
  cd .. && ./acte.sh enregistrer           # doit rester VALID
  ```
  Piège rencontré : un pair a démarré avant que CouchDB ait créé le nouveau compte (`401 Name or password is incorrect`). Un `docker start` du pair suffit.
- Faille 1 → `VERSION=1.2 ./reseau.sh chaincode` (repasse en AND). Preuve : une transaction endossée par l'Org1 seule donne maintenant `ENDORSEMENT_POLICY_FAILURE`.
- Failles 5 et 6 → nouvelle identité `passerelle-v2` (1 an) inscrite à l'AC Org1, passerelle relancée avec `--hote 127.0.0.1 --tls cert cle --jeton fichier`.
- Failles 3 et 7 → une clé qui a fuité **se révoque**, nettoyer Git ne suffit pas (toutes les copies du dépôt la contiennent). Identités individuelles (`amina`, `kossi`, `admin-exploitation`) puis révocation de `org1admin` dans le canal (voir le défi).

**Superviser** (`surveillance/`) :
```bash
bash securite/inscrire-supervision.sh                     # certificats clients pour Prometheus
cd surveillance
umask 077; openssl rand -base64 12 | tr -d '/+=' > .grafana-mdp
GRAFANA_MDP="$(cat .grafana-mdp)" docker compose up -d
```
- Prometheus : http://localhost:9090 (Status › Targets, Alerts). Grafana : http://localhost:3000, compte `admin`, mot de passe dans `.grafana-mdp`.
- `prometheus/prometheus.yml` a été modifié : un job HTTPS par organisation avec son certificat client (`tls_config`), sinon les cibles tombent après le TLS mutuel.
- Déclencher les alertes : `docker stop orderer2.example.com` (→ `OrdonnanceurInjoignable` après 30 s) et 6 appels `AnnulerActe` au nom de l'Org1 (→ `EchecsDEndossement`). Captures dans `lab-s2/captures/`.

**Le défi — révoquer une identité dans le canal** (guide §10) :
1. `fabric-ca-client revoke -e agent-compromis -r keycompromise --gencrl …` → l'AC produit une **CRL** (liste de certificats révoqués).
2. Révoquer dans l'AC ne suffit pas : les pairs vérifient les identités avec la **configuration du canal**. On la récupère (`peer channel fetch config`), on y ajoute la CRL (`jq`), on calcule la différence (`configtxlator compute_update`), on l'emballe, on la soumet (`peer channel update`).
3. Qui signe ? La valeur modifiée a pour `mod_policy` `Admins` de l'Org1 = **une** signature d'un admin Org1.
4. Vérification : l'identité révoquée reçoit `access denied … The certificate has been revoked` ; les autres passent.
Sur macOS : `base64 -w0 < fichier` s'écrit `base64 -i fichier`.

### 5.4 Arrêter proprement (à la fin de chaque séance)

```bash
cd lab-s2
kill $(cat passerelle/passerelle.pid) 2>/dev/null
(cd surveillance && docker compose down -v)
./reseau.sh bas
```

---

## 6. Lab S3 — auditer un chaincode et vérifier un journal transparent

**But** : (1) trouver, prouver par des tests et corriger les défauts d'un chaincode livré par un prestataire ; (2) écrire un vérificateur de preuves de Merkle. Pas de réseau Fabric : les tests utilisent un **faux pair** en mémoire (`fauxstub_test.go`).

### 6.1 Les fichiers

| Fichier | Rôle |
|---|---|
| `lab-s3/chaincode-origine/` | Copie du code **d'origine** du prestataire (pour prouver que les tests échouent dessus) |
| `lab-s3/chaincode/etatcivil/contrat.go` | Le contrat **corrigé** (version 2.1) |
| `lab-s3/chaincode/etatcivil/audit_test.go` | **Tes 9 tests d'audit** (un ou deux par défaut) |
| `lab-s3/chaincode/etatcivil/aides_audit_test.go` | Petites fonctions d'aide pour ces tests (une version par interface) |
| `lab-s3/chaincode/collections_config.json` | La collection de données privées (noms des personnes) |
| `lab-s3/tableau-defauts.md` | **Le livrable principal** : défaut, conséquence, correction, test |
| `lab-s3/preuves-rouges.txt` | La sortie des tests **avant** correction (preuve demandée) |
| `lab-s3/sortie-*.txt` | Sorties de gosec, semgrep et des tests verts |
| `lab-s3/regles-semgrep/defi.yaml` | Tes règles semgrep (défi) |
| `lab-s3/journal/verifier.py` | **Ton vérificateur** de preuves (partie 2) |

### 6.2 Lancer les tests

```bash
source commun/env-mac.sh
cd lab-s3/chaincode
go test ./... -count=1                     # ok etatcivil/etatcivil
go test ./... -count=1 -v                  # le détail : 14 PASS (9 TestV… + 5 du prestataire)
go test ./... -run TestV3 -v -count=1      # un seul test

cd ../chaincode-origine
go test ./... -run TestV -count=1 -v       # sur le code d'origine : les 9 TestV… ÉCHOUENT (c'est la preuve)

cd ../journal
python -m pytest -q                        # 10 passed
python -m pytest -q -k "feuille or inclusion"   # socle : 5 passed
python -m pytest -q -k coherence           # approfondissement : 4 passed
grep -n arbre verifier.py                  # doit ne rien afficher (le vérificateur ne fait pas confiance à arbre.py)
```
`-count=1` empêche Go de réutiliser un ancien résultat en cache.

### 6.3 Les outils automatiques

```bash
cd lab-s3/chaincode
gosec ./...                                                   # Issues : 0
cd ..
semgrep --config regles-semgrep/chaincode-base.yaml chaincode-origine --metrics=off   # 1 résultat : time.Now
semgrep --config regles-semgrep/ chaincode-origine --metrics=off                     # avec tes règles : 6 résultats
semgrep --config regles-semgrep/ chaincode --metrics=off                             # sur le corrigé : 0
```
La leçon du lab : **gosec ne trouve rien** et les règles fournies ne trouvent qu'un défaut sur sept. Les outils ne connaissent pas Fabric ; la revue manuelle trouve le reste.

### 6.4 Les 7 défauts, expliqués simplement

La méthode : pour chaque fonction publique, 4 questions. Qui peut l'appeler ? Le résultat est-il le même sur chaque pair ? Ce qu'elle lit sera-t-il revérifié ? Qu'est-ce qui devient visible ?

| # | Où | Le défaut en une phrase | Pourquoi c'est grave | La correction |
|---|---|---|---|---|
| V1 | `EnregistrerNaissance` | La date vient de l'horloge du pair (`time.Now()`). | Org1 et Org2 exécutent la même transaction à quelques millisecondes d'écart → résultats différents → transaction rejetée (ou date dépendante du pair). | `GetTxTimestamp()` : l'heure de la transaction, la même pour tous. |
| V2 | `PublierStatistiques` | Parcours d'une `map` Go, dont l'ordre est **volontairement aléatoire**. | Deux pairs produisent la liste dans un ordre différent → endossements discordants. | Trier les communes avant de parcourir. |
| V3 | `AnnulerActe` | Aucune vérification de l'appelant. | N'importe quel membre peut annuler l'acte de naissance d'un enfant. | Exiger l'Org2 **et** l'attribut de certificat `role=officier`. |
| V4 | `EnregistrerNaissance` | Noms de l'enfant et de la mère en clair dans l'état public. | Copiés chez tous les membres, pour toujours, impossible à effacer. | Noms passés par le **champ transitoire** (pas inscrit dans le bloc) et rangés dans une **collection privée** de l'Org1 ; le n° de dossier remplacé par son empreinte SHA-256. |
| V5 | `EnregistrerNaissance` | L'anti-doublon utilise une **requête riche** CouchDB, que Fabric ne revérifie pas à la validation. | Deux transactions simultanées pour le même dossier passent toutes les deux : deux actes pour un enfant. | Un index par **clé composite** lu avec `GetState` : revérifié par MVCC, la seconde est rejetée. |
| V6 | `EnregistrerNaissance` | Écrit le compteur puis le **relit** « pour être sûr ». | En Fabric, une transaction ne voit pas ses propres écritures : le numéro relu est l'ancien (0, 1, 2… au lieu de 1, 2, 3). | Garder la valeur calculée `precedent + 1`. |
| V7 | `PublierStatistiques` | État gardé dans une **variable globale**. | Chaque pair a sa propre copie, remise à zéro à chaque redémarrage : statistiques fausses et différentes. | Calculer à partir des compteurs de l'état. |

Socle = V1, V2 (déterminisme), V3 (accès), V4 (confidentialité). Approfondissement = V5, V6 (validation), V7 (mémoire).

**Le cycle de preuve** pour chaque défaut (c'est ce que l'enseignant note) : écrire un test qui démontre le défaut → le lancer sur le code d'origine : **rouge** (sortie gardée dans `preuves-rouges.txt`) → corriger → relancer : **vert**, et les tests du prestataire passent encore.

**Changement d'interface** : la correction de V4 retire les noms des arguments, et celle de V2/V7 ajoute la liste des communes en argument. Les tests du prestataire ont donc été **adaptés** (via une petite aide `personne()` dans `contrat_test.go`). C'est normal et c'est signalé dans le tableau : en vrai, il faudrait mettre à jour les applications clientes de tout le consortium avant de déployer.

**Les techniques de test** (fournies par le faux pair) : `s.copie()` simule deux pairs ; `s.valider()` engage une transaction ; `s.requetesRiches` compte les requêtes riches ; `s.etatContient("texte")` cherche une donnée en clair.

### 6.5 Partie 2 — le journal transparent (`verifier.py`)

Un **journal transparent** (comme Certificate Transparency) est un arbre de Merkle auquel on ne fait qu'ajouter. Il publie sa « tête » (taille + racine). Deux preuves :
- **inclusion** : « l'entrée X est bien à la position i de l'arbre de taille n » ;
- **cohérence** : « l'arbre de taille n₂ prolonge celui de taille n₁ sans rien avoir modifié ».

Conventions : feuille = `SHA-256(0x00 ‖ entrée)`, nœud = `SHA-256(0x01 ‖ gauche ‖ droite)` (le préfixe empêche de confondre une feuille et un nœud).

Fonctions écrites, en suivant **ligne à ligne** l'algorithme de la RFC 9162 donné dans le guide :
- `empreinte_feuille` : une ligne.
- `verifier_inclusion` : on remonte de la feuille à la racine en combinant avec chaque empreinte du chemin, à gauche ou à droite selon la position (`fn`, `sn`). Attention à la condition finale `sn == 0`, sinon un chemin incomplet serait accepté.
- `verifier_coherence` : recalcule en même temps l'ancienne et la nouvelle racine. Si l'ancienne taille est une puissance de 2 (`n & (n-1) == 0`), on ajoute l'ancienne racine en tête de la preuve.
- `temoin` (défi) : si deux clients ont reçu deux racines **différentes pour la même taille**, le journal ment (un arbre en ajout seul n'a qu'une racine par taille). C'est pour cela qu'il faut des témoins qui comparent : un journal peut mentir à chacun, pas à tous à la fois.

Règle importante : `verifier.py` **n'importe pas** `arbre.py`. Un vrai client n'a pas toutes les entrées ; il n'a que l'empreinte, la position, la taille, le chemin et la racine.

### 6.6 Le défi semgrep

`regles-semgrep/defi.yaml` contient 5 règles écrites après la revue manuelle (variable globale, parcours de map globale, requête riche avant écriture, relecture de sa propre écriture, écriture sans contrôle d'identité). Elles trouvent 5 des 7 défauts sur le code d'origine et se taisent sur le code corrigé. Le tableau des défauts liste, pour chacune, ce qu'elle **rate** (faux négatifs) et ce qu'elle **signale à tort** (faux positifs) : c'est ce qui distingue une règle utile d'une règle bruyante.

---

## 7. Git : enregistrer et pousser ton travail

```bash
git status                       # ce qui a changé
git add -A                       # tout préparer (le .gitignore exclut les secrets)
git diff --cached --name-only | grep -v GUIDE-JACOB.md | xargs grep -lIs "PRIVATE KEY"   # doit ne rien afficher !
git commit -m "Lab S2 : …"
git push                         # vers GitHub (clé SSH github-perso)
```

Particularités de ton dépôt :
- Le remote utilise ta clé SSH perso : `git@github-perso:JacobGomez325/blockchain-tp.git` (l'alias `github-perso` est dans `~/.ssh/config`).
- Le dépôt GitHub a été créé en **SHA-256** ; le dépôt local a donc été converti dans ce format. Si tu reclones, Git s'en occupe tout seul. Si un jour `git push` dit `the receiving end does not support this repository's hash algorithm`, c'est un décalage de format entre les deux dépôts.
- Avant chaque commit, la commande `grep "PRIVATE KEY"` ci-dessus est ta ceinture de sécurité. Une clé poussée sur GitHub est à considérer comme compromise, même supprimée ensuite (c'est exactement la faille 3 du lab S2).

---

## 8. Dépannage

| Symptôme | Cause | Remède |
|---|---|---|
| `ModuleNotFoundError: simpy` (ou networkx…) | `.venv` pas activé | `source commun/env-mac.sh` |
| `operation not permitted: ./reseau.sh` | Quarantaine macOS | `xattr -dr com.apple.quarantine lab-s2` ou `bash reseau.sh …` |
| `declare: -A: invalid option` / `timeout: command not found` | bash 3 de macOS, pas de `timeout` | `source commun/env-mac.sh` |
| `peer: command not found` | Binaires Fabric hors du PATH, ou Fabric pas installé | `source commun/env-mac.sh` ; sinon `bash commun/installer-fabric.sh` |
| `bind: address already in use` (7050, 7051…) | Ancien réseau encore lancé | `./reseau.sh bas`, puis `docker ps -a` |
| `Cannot connect to the Docker daemon` | Docker Desktop fermé | Le lancer, attendre « Engine running » |
| `./reseau.sh raft` : `Status: 405` / `channel already exists` | Canal déjà créé | `./reseau.sh bas` puis recommencer |
| `acte.sh` : `SERVICE_UNAVAILABLE -- no Raft leader` | Moins de 2 ordonnanceurs Raft sur 3 | Relancer un ordonnanceur, attendre ~10 s |
| `acte.sh` : `timed out waiting for txid` | Pas de quorum (BFT) ou changement de vue | Relancer ; réessayer toutes les 15 s (jusqu'à 1 min) |
| Pair « Exited » après `appliquer.sh` | CouchDB pas prêt / mauvais identifiants | `docker logs peer0.org1.example.com` ; `docker start peer0.org1.example.com` |
| `configtxlator … open /dev/stdout: permission denied` | Particularité macOS | `--output fichier.json` puis `jq` sur le fichier |
| `ÉCHEC Mémoire 0 Go` dans `verifier-env.sh` | Le script lit la mémoire façon Linux | À ignorer sur Mac |
| Un test Go passe ou échoue selon l'ordre | État global partagé (c'est le défaut V7 !) | `go test -run NomDuTest -count=1` |

---

## 9. Questions probables de l'enseignant

Prépare une réponse courte, avec un chiffre mesuré, pour chacune.

**S1**
- *Pourquoi un bloc plus rapide augmente-t-il les forks ?* La probabilité dépend de d/T ; à d = 10 s, passer de T = 600 s à 60 s multiplie les forks par 9 (0,017 → 0,147).
- *Pourquoi Fabric n'a-t-il pas de forks ?* Un seul leader propose, un quorum valide ; pas de production concurrente.
- *Pourquoi Nakamoto sous-estime-t-il le risque ?* Il modélise l'avance de l'attaquant par une loi de Poisson ; la réalité est une binomiale négative. q = 0,25, z = 6 : 5 % annoncé, 6,9 % réel.
- *Expliquez le fork à n = 4 avec 2 byzantins.* Quorum 3 ; deux quorums ont 2 membres communs ; si ces deux-là mentent tous les deux, plus aucun honnête ne bloque le second bloc.
- *Pourquoi Sybil échoue dans Fabric ?* Les identités sont des certificats délivrés par l'AC d'une organisation membre et vérifiés par le MSP du canal : impossible d'en fabriquer.

**S2**
- *Combien d'ordonnanceurs pour tolérer 2 pannes ?* Raft 5 (2f + 1), SmartBFT 7 (3f + 1) ; BFT doit aussi résister aux menteurs.
- *Que deviennent les transactions pendant l'arrêt ?* Refusées, perdues ou inscrites plus tard selon le cas : nous avons observé les trois. Un timeout = résultat inconnu.
- *Pourquoi ne pas simplement supprimer la clé de l'historique Git ?* Toutes les copies existantes la contiennent : la clé est compromise, il faut la révoquer et la remplacer.
- *Pourquoi `/logspec` est-il dangereux ?* Un attaquant rend les journaux muets avant d'agir, sans rien casser, et le changement n'est pas journalisé.
- *Combien de signatures pour la mise à jour du canal ?* Une : `mod_policy` = Admins de l'Org1, règle « 1 parmi les admins Org1 ». Si l'admin compromis est celui de l'Org1, l'attaquant peut faire de même ; d'où l'intérêt d'une politique à plusieurs signatures.

**S3**
- *Pourquoi gosec ne trouve-t-il rien ?* Il cherche les défauts d'un programme Go ordinaire ; il ne sait pas qu'une map ou une variable globale est grave dans un chaincode.
- *Pourquoi un test qui passe avant la correction ne prouve rien ?* Il ne teste pas le défaut. La preuve, c'est rouge avant, vert après.
- *Pourquoi une requête riche est-elle dangereuse dans une écriture ?* Fabric ne revérifie pas son résultat à la validation (lecture fantôme) ; une lecture par clé est revérifiée (MVCC).
- *Empreinte ou collection privée pour les noms ?* La collection privée garde la donnée utilisable par l'état civil et purgeable ; l'empreinte seule la sortirait du système. Une empreinte de donnée à faible entropie se retrouve par essais.
- *Pourquoi `verifier.py` n'importe pas `arbre.py` ?* Le client d'un journal n'a pas toutes les entrées ; il ne doit dépendre que de la preuve.

---

## 10. Petit glossaire

| Terme | Sens |
|---|---|
| **AC** (autorité de certification) | Délivre et révoque les certificats d'une organisation (`fabric-ca`). |
| **Byzantin** | Nœud qui ment ou se comporte arbitrairement (pire qu'une panne). |
| **Chaincode** | Le contrat intelligent de Fabric (ici en Go). |
| **Champ transitoire** | Données envoyées au pair pour l'exécution mais **pas** inscrites dans le bloc. |
| **Clé composite** | Clé construite à partir de plusieurs valeurs (`CreateCompositeKey`), utile comme index. |
| **Collection privée** | Données partagées seulement entre certaines organisations ; seul leur hash va dans le bloc. |
| **CRL** | Liste des certificats révoqués, publiée dans la configuration du canal. |
| **Endossement** | Exécution et signature d'une transaction par des pairs avant ordonnancement. |
| **Finalité** | Le moment où un bloc ne peut plus être annulé (probabiliste ou immédiate). |
| **MSP** | Définition d'une organisation dans le canal : ses AC, ses rôles, sa CRL. |
| **MVCC** | Contrôle à la validation : ce que la transaction a lu n'a pas changé depuis l'endossement. |
| **Quorum** | Nombre minimal de votes pour décider (majorité en Raft, 2f + 1 en BFT). |
| **STRIDE** | Grille de menaces : Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege. |
| **TLS mutuel** | Le serveur **et** le client présentent un certificat. |
| **Vue / changement de vue** | En BFT, la période d'un leader ; on change de vue pour remplacer un leader défaillant. |
