# Mon guide des labs S1 · S2 · S3 — sécurité de la blockchain

**Pour :** GOMEZ Jacob, parcours SI/SRC, travail en solo · **Mis à jour :** 1ᵉʳ décembre 2026
**Dépôt :** https://github.com/JacobGomez325/blockchain-tp

Ce guide explique, depuis zéro, ce que chaque lab demande, ce qui a été fait, **comment le refaire toi-même avec une seule commande `make` par étape**, ce que chaque commande fait réellement, ce que tu dois voir à l'écran, et ce qu'il faut comprendre pour en parler à l'enseignant. Les guides officiels (`Guide_Lab_S1…pdf`, etc.) restent la référence.

Toutes les commandes de ce guide ont été lancées et vérifiées sur ton Mac le 1ᵉʳ décembre 2026 ; les sorties montrées sont réelles.

---

## Sommaire

0. [En 30 secondes](#0-en-30-secondes)
1. [Le point : fait / reste à faire](#1-le-point--fait--reste-à-faire)
2. [Les idées de base, en 5 minutes](#2-les-idées-de-base-en-5-minutes)
3. [`make` : qu'est-ce que c'est, et comment l'utiliser](#3-make--quest-ce-que-cest-et-comment-lutiliser)
4. [Préparer ton Mac (une fois)](#4-préparer-ton-mac-une-fois)
5. [Lab S1 — attaques de consensus en simulation](#5-lab-s1--attaques-de-consensus-en-simulation)
6. [Lab S3 — auditer un chaincode et vérifier un journal transparent](#6-lab-s3--auditer-un-chaincode-et-vérifier-un-journal-transparent)
7. [Lab S2 — déployer, éprouver, chasser, durcir un réseau Fabric](#7-lab-s2--déployer-éprouver-chasser-durcir-un-réseau-fabric)
8. [Lire la sortie d'un test](#8-lire-la-sortie-dun-test)
9. [Git : enregistrer et pousser ton travail](#9-git--enregistrer-et-pousser-ton-travail)
10. [Dépannage](#10-dépannage)
11. [Questions probables de l'enseignant](#11-questions-probables-de-lenseignant)
12. [Petit glossaire](#12-petit-glossaire)
13. [Annexe : toutes les commandes `make`](#13-annexe--toutes-les-commandes-make)

---

## 0. En 30 secondes

Ouvre un terminal dans le dossier du projet, puis :

```bash
cd ~/Desktop/labs-perso/projet-jacob-blockchain
make                 # la liste de toutes les commandes, avec une phrase chacune
make tests           # tous les tests des labs S1 et S3 (environ 1 minute) → doit finir par « TOUS LES TESTS S1 ET S3 PASSENT »
```

Pour le lab S2 (réseau Fabric, Docker Desktop allumé), le parcours complet tient en 11 commandes, détaillées en section 7 :

```bash
make s2-raft s2-chaincode     # 1. réseau + contrat
make s2-piege                 # 2. le réseau « piégé » à auditer
make s2-preuves               # 3. constat : les failles apparaissent en ÉCHEC
make s2-politique-and s2-durcir s2-passerelle   # 4. les corrections
make s2-preuves               # 5. preuve : tout passe en OK
make s2-supervision           # 6. Prometheus + Grafana
make s2-captures              # 7. alertes déclenchées et photographiées
make s2-defi                  # 8. révocation d'une identité dans le canal
make s2-arreter               # 9. tout arrêter en fin de séance
```

---

## 1. Le point : fait / reste à faire

### Ce qui est fait

| Lab | Palier atteint | Résultat vérifiable (commande) | Livrables (fichiers à rendre) |
|---|---|---|---|
| **S1** | Défi (plafond 20/20) | `make s1-tests` → 18 passed | `lab-s1/simulateur.py`, `lab-s1/lab-s1.ipynb` (exécuté, 4 graphiques, réponses Q1-Q8), `lab-s1/analyse-s1.pdf` |
| **S2** partie 1 | — | 10 expériences réelles, heures et messages exacts | `lab-s2/fiche-observations.md` |
| **S2** partie 2 | Défi (plafond 20/20) | `make s2-preuves` → 11 OK ; `make s2-captures` ; `make s2-defi` | `lab-s2/modele-rapport-audit.md` (avec captures), `lab-s2/durcissement/durci.yaml`, `lab-s2/captures/` |
| **S3** | Défi (plafond 20/20) | `make s3-tests` → 14 PASS + 10 passed ; `make s3-outils` | `lab-s3/chaincode/` (corrigé + `audit_test.go`), `lab-s3/tableau-defauts.md`, `lab-s3/journal/verifier.py`, `lab-s3/regles-semgrep/defi.yaml` |
| Outils | — | `make` | `Makefile` + les petits scripts qu'il appelle (section 13) |

Rappel du barème (le même pour les trois labs) : le palier fixe le **plafond** (socle 12, approfondissement 16, défi 20) ; la **qualité de l'analyse** fixe la note dans ce plafond. Il faut donc savoir expliquer ce qui a été fait : c'est l'objet des sections 5 à 7 et 11.

### Ce qui reste — à toi

| # | À faire | Pourquoi | Comment |
|---|---|---|---|
| 1 | **T'approprier chaque livrable** | L'enseignant évalue la compréhension. | Refais les commandes des sections 5 à 7 en lisant les explications, puis entraîne-toi sur la section 11. |
| 2 | **Vérifier la visibilité du dépôt GitHub** | Il contient les guides PDF et le support du cours. | GitHub › le dépôt › Settings › General › Danger Zone › Change visibility › Private. |
| 3 | **Choisir l'adresse e-mail des commits** | Les commits portent `jacob@thecreativemind.io` (ton adresse Git globale). | Pour ton adresse perso : `git config user.email "ton@perso"` dans le dossier (les prochains commits). |
| 4 | **Prévenir l'enseignant** | S2 partie 2 se fait normalement à deux binômes ; tu as travaillé seul et sur Mac (Option A). | C'est écrit dans le rapport ; dis-le aussi à l'oral et demande le format de remise. |
| 5 | **Une répétition avant la séance** | Pour ne rien découvrir le jour J. | `make tests`, puis le parcours S2 de la section 0 (≈ 15 min), puis `make s2-arreter`. |

### Ce qui n'est PAS dans le dépôt (exprès)

- `fabric-samples/` (3 Go : `make installer-fabric` le réinstalle) et `.venv/` (`make installer` le recrée).
- **Tous les secrets** : `lab-s2/durcissement/.env` (mot de passe CouchDB), `lab-s2/surveillance/.grafana-mdp`, `lab-s2/passerelle/jeton.txt` et `tls/`, `lab-s2/securite/*/` (certificats de supervision), `lab-s2/defi/`. Les scripts les recréent quand il le faut.
- `lab-s2/config-reseau/` : le dépôt piégé de « l'équipe précédente », qui contient une clé privée d'administrateur. Il ne doit jamais partir sur GitHub.
- Les dossiers `vendor/` (dépendances Go téléchargées) et `.outils/` (raccourci `timeout`).

---

## 2. Les idées de base, en 5 minutes

**Un registre (blockchain)** : une liste de blocs ; chaque bloc contient des transactions et l'empreinte (hash) du bloc précédent. Modifier un ancien bloc change son empreinte et casse la chaîne : la falsification se voit.

**Le consensus** : la règle par laquelle des machines qui ne se font pas forcément confiance se mettent d'accord sur le bloc suivant. Deux familles, et c'est **le fil rouge des trois labs** :

| | Registre **ouvert** (type Bitcoin, preuve de travail) | Registre **d'organisations** (Hyperledger Fabric) |
|---|---|---|
| Qui produit les blocs | N'importe qui, en concurrence | Un service d'ordonnancement (Raft ou SmartBFT), avec un leader |
| Identités | Anonymes, gratuites | Certificats délivrés par l'autorité de certification (AC) de chaque organisation |
| Forks | Possibles (deux blocs trouvés en même temps) | Aucun, tant que les hypothèses tiennent |
| Finalité | **Probabiliste** : on attend z confirmations ; le risque baisse sans jamais s'annuler | **Immédiate** : un bloc livré est définitif |
| En cas de panne | Continue (au prix de forks) | S'arrête s'il n'y a plus de quorum (choix de la sûreté) |

**Raft** tolère des **pannes** (un nœud qui s'arrête) : il faut une majorité, donc `n = 2f + 1` (3 nœuds pour 1 panne, 5 pour 2).
**SmartBFT / PBFT** tolère des nœuds **malhonnêtes** (« byzantins », qui mentent) : `n = 3f + 1` (4 nœuds pour 1, 7 pour 2). Raison : deux quorums doivent toujours avoir au moins un honnête en commun (« intersection des quorums »).

**Hyperledger Fabric, une phrase par pièce** :
- **Pair** (peer) : garde une copie du registre et de l'**état** (la base CouchDB : la valeur actuelle de chaque clé), et exécute le **chaincode** (le contrat intelligent, ici en Go).
- **Endossement** : le client envoie sa transaction à des pairs, qui l'exécutent et la signent. La **politique d'endossement** dit qui doit signer (ex. `AND(Org1, Org2)` : les deux organisations).
- **Ordonnanceurs** (orderers) : mettent les transactions endossées en ordre et fabriquent les blocs.
- **Validation** : chaque pair revérifie les signatures et que ce qui a été lu n'a pas changé entre-temps (contrôle **MVCC**), puis applique le bloc.
- **MSP / AC** : chaque organisation a son autorité de certification ; le canal contient la liste des AC acceptées et des certificats révoqués (**CRL**).
- **Canal** : un registre partagé par un groupe d'organisations, ici `etatcivil`.

**Le cas d'usage** : un consortium d'état civil. L'Org1 (service d'état civil) enregistre les naissances ; l'Org2 (organisme régional) peut annuler un acte frauduleux. Le registre ne doit contenir **aucune donnée personnelle** en clair.

---

## 3. `make` : qu'est-ce que c'est, et comment l'utiliser

`make` est un outil de développeur présent sur tous les Mac. Il lit un fichier nommé **`Makefile`** (à la racine du projet), qui est une liste de **recettes** : chaque recette a un nom (la « cible ») et les commandes qu'elle lance. Au lieu de retenir 10 commandes longues, tu tapes `make <nom>`.

```bash
make                          # sans nom : affiche la liste des recettes, groupées par lab
make s1-tests                 # lance la recette « s1-tests »
make s2-raft s2-chaincode     # plusieurs recettes à la suite ; s'arrête à la première qui échoue
make s2-acte ID=ACTE-2026-0042   # une recette avec un paramètre
make -n s2-durcir             # « à blanc » : affiche ce que la recette lancerait, sans rien lancer
```

Ce que fait le `Makefile` pour toi, à chaque commande :
- il règle le **chemin des outils** (`PATH`) : bash 5 et `coreutils` de Homebrew, les binaires Fabric, `gosec`, et le Python du `.venv`. Tu n'as **plus besoin** de `source commun/env-mac.sh` quand tu passes par `make` (ce script reste utile si tu tapes les commandes à la main) ;
- il crée le raccourci `timeout` (absent de macOS, utilisé par les scripts du lab) ;
- il affiche chaque commande avant de la lancer : tu vois toujours ce qui se passe réellement.

Quand une recette fait plusieurs choses (durcir, superviser, photographier, révoquer), elle appelle un **petit script commenté** que tu peux lire : la liste est en section 13. Chaque script affiche ses étapes en bleu (`== 1. … ==`) et explique en gris ce qu'il fait.

---

## 4. Préparer ton Mac (une fois)

Tout ceci est **déjà fait** sur ton Mac. Cette section sert si tu repars de zéro (autre Mac, dépôt recloné).

**Prérequis** (une fois) : Homebrew (https://brew.sh), Docker Desktop (Settings › Resources : 8 Go de mémoire, 4 processeurs), Google Chrome, puis :

```bash
brew install go bash coreutils jq git
git clone git@github-perso:JacobGomez325/blockchain-tp.git
cd blockchain-tp
make installer          # crée .venv (Python du cours + semgrep), installe gosec
make installer-fabric   # S2 seulement : Fabric 3.1.5 et ses images Docker (15-30 min, ~3 Go)
make verifier           # contrôle de l'environnement
```

Pourquoi `bash` et `coreutils` ? Les scripts du kit sont écrits pour Linux : ils ont besoin de bash 4 ou plus (`declare -A`) et de la commande `timeout`, absents de macOS.

**Ce que tu dois voir** à `make verifier` :
```
Bilan : 26 OK, 0 ATTENTION, 1 ÉCHEC
```
La seule ligne `ÉCHEC` est `Mémoire 0 Go`. C'est un **faux problème** : le script lit la mémoire à la façon de Linux (`/proc/meminfo`), qui n'existe pas sur Mac. Docker a bien 12 Go.

**Un piège macOS déjà réglé** : le kit est arrivé par WhatsApp, et macOS a marqué ses fichiers « en quarantaine » (`operation not permitted: ./reseau.sh`). Remède, déjà appliqué : `xattr -dr com.apple.quarantine lab-s2`.

---

## 5. Lab S1 — attaques de consensus en simulation

**But** : mesurer par simulation ce que dit le cours sur la sûreté des deux familles de consensus. Pas de réseau Fabric, seulement Python.

### 5.1 Les fichiers

| Fichier | Rôle |
|---|---|
| `lab-s1/simulateur.py` | **À compléter** (fait) : 7 fonctions. |
| `lab-s1/pbft.py` | Fourni : un mini-simulateur PBFT (quorum, leader qui ment). |
| `lab-s1/test_simulateur.py` | Fourni : 18 tests qui vérifient les 7 fonctions. |
| `lab-s1/lab-s1.ipynb` | **Rendu** : exécute tout, trace les graphiques, contient les réponses. |
| `lab-s1/analyse-s1.md` → `.pdf` | **Rendu** : la page d'analyse (on rend le PDF). |
| `lab-s1/faire-pdf.py` | Petit outil : transforme le `.md` en page prête à imprimer en PDF. |

### 5.2 Les commandes

| Commande | Ce qu'elle fait | Ce que tu dois voir |
|---|---|---|
| `make s1-tests` | Lance les 18 tests (`pytest`) | `18 passed` |
| `make s1-socle` | Seulement les 14 tests du socle (`pytest -m socle`) | `14 passed, 4 deselected` |
| `make s1-approfondissement` | Les 3 tests de la rétention de blocs | `3 passed, 15 deselected` |
| `make s1-defi` | Le test Sybil / éclipse | `1 passed, 17 deselected` |
| `make s1-notebook` | Ré-exécute tout le notebook (≈ 45 s) : graphiques et chiffres recalculés | `OK : lab-s1/lab-s1.ipynb ré-exécuté` |
| `make s1-jupyter` | Ouvre Jupyter Lab dans le navigateur pour lire ou modifier le notebook | une page sur `http://localhost:8888` ; `Ctrl+C` deux fois pour arrêter |
| `make s1-pdf` | Regénère `analyse-s1.pdf` à partir de `analyse-s1.md` | `OK : lab-s1/analyse-s1.pdf regénéré` ; vérifie qu'il tient sur une page |

Pourquoi des « marques » (`-m socle`) ? Les tests sont étiquetés par palier dans `test_simulateur.py` (`@pytest.mark.socle`…). Le guide officiel demande de lancer les tests de son palier au fur et à mesure.

### 5.3 Ce que vérifient les 18 tests

| Tests | Fonction | Ce qu'on vérifie |
|---|---|---|
| 3 + 1 | `approx_forks`, `simuler_forks` | Trois valeurs de la formule, et la simulation à 0,03 près de la formule |
| 4 + 1 | `nakamoto`, `simuler_course` | Quatre valeurs de la formule de Nakamoto ; la simulation à 0,02 près de la valeur exacte |
| 5 | `chercher_forks` | Nombre d'essais = 2^(honnêtes) ; fork si et seulement si byzantins > f |
| 2 + 1 | `simuler_retention` | Suit la théorie d'Eyal et Sirer à 0,015 près ; seuils 1/3 et 1/4 |
| 1 | `est_eclipsee`, `proba_eclipse_theorique` | La mesure suit la théorie ; 2 ancres → 0 éclipse |

### 5.4 Les 7 fonctions, expliquées simplement

**Socle A — les forks (`approx_forks`)**. Un bloc met `d` secondes à se propager ; un bloc est trouvé en moyenne toutes les `T` secondes. Si quelqu'un trouve un bloc pendant ces `d` secondes, il ne connaît pas le précédent : fork. Le temps entre deux blocs suit une loi exponentielle, d'où `P(fork) = 1 − e^(−d/T)`. Mesure clé : `d = 10 s, T = 60 s` → **0,154** (formule), 0,147 (simulation). L'écart : un producteur qui trouve deux blocs d'affilée ne fait pas de fork avec lui-même (facteur `1 − 1/20` avec 20 producteurs).

**Socle B — réécrire l'historique (`nakamoto`, `simuler_course`)**. Un attaquant a une part `q` de la puissance. Une transaction a `z` confirmations. Il mine en secret une branche concurrente et gagne si elle devient plus longue.
- `nakamoto(q, z)` : la formule du papier Bitcoin (2008), qui suppose que l'avance de l'attaquant suit une loi de Poisson. Approximative.
- `simuler_course(q, z)` : on joue la course 20 000 fois (graine fixe = résultats reproductibles). Phase 1 : on tire des blocs jusqu'à ce que les honnêtes en aient z (l'attaquant mine aussi). Phase 2 : marche aléatoire du retard, jusqu'à 0 (succès) ou 60 (abandon).
- Résultat : `q = 0,25, z = 6` → Nakamoto **0,0499**, simulation **0,0693**, valeur exacte (Rosenfeld) **0,0687**. Nakamoto **sous-estime** le risque.

**Socle C — PBFT (`chercher_forks`)**. On essaie **toutes** les façons dont un leader menteur peut envoyer le bloc A à certains honnêtes et B aux autres, et on compte les forks. Aucun fork tant que les menteurs sont ≤ f ; des forks dès qu'ils dépassent f. `(4 nœuds, 2 menteurs)` → 2 forks sur 4. Et 6 nœuds ne tolèrent qu'un menteur, comme 4.

**Approfondissement — rétention de blocs (`simuler_retention`)**. Un mineur garde ses blocs secrets et les publie au bon moment pour faire perdre leur travail aux honnêtes (Eyal et Sirer, 2014). Machine à états codée ligne par ligne d'après le tableau du guide (§5.2). Au-delà du seuil `(1 − γ)/(3 − 2γ)` (1/3 si γ = 0), tricher rapporte plus que d'être honnête.

**Défi — Sybil et éclipse**. Un attaquant crée des identités gratuites (Sybil) pour qu'une victime ne soit connectée qu'à lui (éclipse). `est_eclipsee` : vrai si tous les voisins de la victime sont Sybil. `proba_eclipse_theorique` : `C(k, s) / C(n − 1 + k, s)`, 0 si `k < s`. 200 Sybil, 8 connexions → 0,168 théorique, 0,155 mesuré ; 2 « ancres » → 0. Dans Fabric, une identité est un certificat délivré par une AC membre : impossible d'en fabriquer.

---

## 6. Lab S3 — auditer un chaincode et vérifier un journal transparent

**But** : (1) trouver, prouver par des tests et corriger les défauts d'un chaincode livré par un prestataire ; (2) écrire un vérificateur de preuves de Merkle. Pas de réseau Fabric : les tests utilisent un **faux pair** en mémoire (`fauxstub_test.go`).

### 6.1 Les fichiers

| Fichier | Rôle |
|---|---|
| `lab-s3/chaincode-origine/` | Copie du code **d'origine** (pour prouver que les tests échouent dessus) |
| `lab-s3/chaincode/etatcivil/contrat.go` | Le contrat **corrigé** (version 2.1) |
| `lab-s3/chaincode/etatcivil/audit_test.go` | **Les 9 tests d'audit** (un ou deux par défaut) |
| `lab-s3/chaincode/etatcivil/aides_audit_test.go` | Aides des tests (une version par interface, ancienne et nouvelle) |
| `lab-s3/chaincode/collections_config.json` | La collection de données privées (noms des personnes) |
| `lab-s3/tableau-defauts.md` | **Le livrable principal** : défaut, conséquence, correction, test |
| `lab-s3/preuves-rouges.txt` | La sortie des tests **avant** correction |
| `lab-s3/regles-semgrep/defi.yaml` | Les 5 règles semgrep du défi |
| `lab-s3/journal/verifier.py` | **Le vérificateur** de preuves (partie 2) |

### 6.2 Les commandes

| Commande | Ce qu'elle fait | Ce que tu dois voir |
|---|---|---|
| `make s3-tests` | `s3-go` puis `s3-journal` | les deux résultats ci-dessous |
| `make s3-go` | `go test` sur le code **corrigé** | 14 lignes `--- PASS` (9 `TestV…` + 5 du prestataire), puis `ok etatcivil/etatcivil` |
| `make s3-preuves-rouges` | Les 9 tests d'audit sur le code **d'origine** | 9 `--- FAIL`, chacun avec une ligne `audit_test.go:NN : …` qui dit ce que le test a montré ; c'est **voulu** : c'est la preuve que le défaut existait |
| `make s3-journal` | `pytest` sur le vérificateur, et contrôle qu'il n'importe pas `arbre.py` | `10 passed` puis `OK : verifier.py n'importe pas arbre.py` |
| `make s3-outils` | gosec et semgrep, sur l'origine puis sur le corrigé | gosec `Issues : 0` ; règles fournies : 1 résultat (`chaincode-time-now`) ; toutes règles sur l'origine : 6 ; sur le corrigé : `0 résultat(s)` |

Exemple réel de `make s3-preuves-rouges` (dernières lignes) :
```
    audit_test.go:177: même état engagé, statistiques différentes : avant=[{Parakou 3} … {Cotonou 8} …] après redémarrage=[]
--- FAIL: TestV7_StatistiquesIndependantesDuProcessus (0.00s)
→ Attendu : 9 FAIL. Chaque ligne « audit_test.go:NN » dit quel défaut le test a montré.
```

**La leçon de `make s3-outils`** : gosec ne trouve rien, et les règles fournies ne trouvent qu'un défaut sur sept. Les outils ne connaissent pas Fabric ; la revue manuelle trouve le reste.

### 6.3 Les 7 défauts, expliqués simplement

La méthode : pour chaque fonction publique, 4 questions. Qui peut l'appeler ? Le résultat est-il le même sur chaque pair ? Ce qu'elle lit sera-t-il revérifié ? Qu'est-ce qui devient visible ?

| # | Où | Le défaut en une phrase | Pourquoi c'est grave | La correction | Le test qui le prouve |
|---|---|---|---|---|---|
| V1 | `EnregistrerNaissance` | La date vient de l'horloge du pair (`time.Now()`). | Org1 et Org2 exécutent à quelques ms d'écart → résultats différents → transaction rejetée. | `GetTxTimestamp()` : l'heure de la transaction, la même pour tous. | Compare la date écrite à l'heure de la transaction ; deux pairs à 1 s d'écart doivent écrire la même chose. |
| V2 | `PublierStatistiques` | Parcours d'une `map` Go, dont l'ordre est **volontairement aléatoire**. | Deux pairs produisent la liste dans un ordre différent. | Trier les communes avant de parcourir. | 30 publications sur 7 communes doivent donner les mêmes octets. |
| V3 | `AnnulerActe` | Aucune vérification de l'appelant. | N'importe quel membre peut annuler l'acte de naissance d'un enfant. | Exiger l'Org2 **et** l'attribut `role=officier`. | 4 appelants non habilités doivent tous recevoir une erreur. |
| V4 | `EnregistrerNaissance` | Noms de l'enfant et de la mère en clair dans l'état public. | Copiés chez tous les membres, pour toujours. | Noms par le **champ transitoire** → **collection privée** de l'Org1 ; dossier remplacé par son empreinte. | Cherche les noms dans l'état public après la transaction. |
| V5 | `EnregistrerNaissance` | L'anti-doublon utilise une **requête riche**, non revérifiée à la validation. | Deux transactions simultanées passent : deux actes pour un enfant. | Index par **clé composite** lu avec `GetState` (revérifié par MVCC). | Compte les requêtes riches ; rejoue deux transactions concurrentes. |
| V6 | `EnregistrerNaissance` | Écrit le compteur puis le **relit**. | En Fabric, une transaction ne voit pas ses propres écritures : numéros 0, 1, 2 au lieu de 1, 2, 3. | Garder la valeur calculée. | Trois actes doivent porter les numéros 1, 2, 3. |
| V7 | `PublierStatistiques` | État gardé dans une **variable globale**. | Chaque pair a sa copie, remise à zéro au redémarrage. | Calculer depuis les compteurs de l'état. | Simule un redémarrage : les chiffres doivent rester les mêmes. |

**Le cycle de preuve** (ce que l'enseignant note) : test qui démontre le défaut → **rouge** sur l'origine (`make s3-preuves-rouges`) → correction → **vert** (`make s3-go`), et les tests du prestataire passent encore.

**Changement d'interface** : la correction de V4 retire les noms des arguments ; celle de V2/V7 ajoute la liste des communes en argument. Les tests du prestataire ont été **adaptés** (aide `personne()` dans `contrat_test.go`) ; c'est signalé dans le tableau, car les applications clientes du consortium doivent suivre.

### 6.4 Partie 2 — le journal transparent (`verifier.py`)

Un **journal transparent** (comme Certificate Transparency) est un arbre de Merkle auquel on ne fait qu'ajouter. Il publie sa « tête » (taille + racine). Deux preuves : **inclusion** (« l'entrée X est à la position i ») et **cohérence** (« l'arbre de taille n₂ prolonge celui de taille n₁ sans rien modifier »). Conventions : feuille = `SHA-256(0x00 ‖ entrée)`, nœud = `SHA-256(0x01 ‖ gauche ‖ droite)`.

- `verifier_inclusion` : on remonte de la feuille à la racine avec le chemin, à gauche ou à droite selon la position. La condition finale `sn == 0` empêche d'accepter un chemin incomplet.
- `verifier_coherence` : recalcule en même temps l'ancienne et la nouvelle racine ; si l'ancienne taille est une puissance de 2, on ajoute l'ancienne racine en tête de la preuve.
- `temoin` (défi) : deux racines **différentes pour la même taille** = le journal ment. Un journal peut mentir à chacun, pas à tous : il faut des témoins qui comparent.
- `verifier.py` **n'importe pas** `arbre.py` : un vrai client n'a pas toutes les entrées.

### 6.5 Le défi semgrep

`regles-semgrep/defi.yaml` : 5 règles (variable globale, parcours de map, requête riche avant écriture, relecture de sa propre écriture, écriture sans contrôle d'identité). Elles trouvent 5 des 7 défauts sur l'origine et se taisent sur le corrigé (`make s3-outils`). Le tableau des défauts liste, pour chacune, ce qu'elle **rate** et ce qu'elle **signale à tort**.

---

## 7. Lab S2 — déployer, éprouver, chasser, durcir un réseau Fabric

**But** : sur un vrai réseau Hyperledger Fabric 3.1 (une dizaine de conteneurs Docker), (1) mesurer ce que Raft et SmartBFT tolèrent ; (2) auditer un réseau mal configuré, le réparer, le superviser, et révoquer une identité compromise.

**Avant tout** : Docker Desktop doit être lancé (icône de la baleine, « Engine running »).

### 7.1 Les commandes de base

| Commande | Ce qu'elle fait | Ce que tu dois voir |
|---|---|---|
| `make s2-raft` | Démarre le réseau (2 pairs, CouchDB, AC, 4 ordonnanceurs dont orderer4 arrêté) et crée le canal `etatcivil` avec 3 consentants Raft. ≈ 1 min | À la fin, 3 lignes `{"status":"active","consensusRelation":"consenter","height":3}` et `orderer4 injoignable ou hors du canal` |
| `make s2-bft` | Même chose en SmartBFT (4 ordonnanceurs). Remplace le réseau Raft. | 4 lignes `consenter` |
| `make s2-chaincode` | Compile et déploie le chaincode `etatcivil`, politique AND. ≈ 1 min | `Approvals: [Org1MSP: true, Org2MSP: true]` |
| `make s2-etat` | Hauteur de la chaîne vue par chaque ordonnanceur, et état des conteneurs | les hauteurs doivent être égales |
| `make s2-leader` | Qui est le leader, d'après les journaux. Détecte tout seul si le réseau est Raft ou SmartBFT | Raft : `Raft leader changed: 0 -> 3 … node=1` = le nœud 3 est leader. SmartBFT : `Changing to leader role, current view: 0, current leader: 1` = le nœud 1 est leader de la vue 0 |
| `make s2-acte` | L'Org1 enregistre une naissance (identifiant automatique, ou `ID=ACTE-2026-0042`) | `committed with status (VALID)` |
| `make s2-lire ID=ACTE-2026-0042` | Lit l'acte sur le pair de l'Org1. **L'acte doit exister** : enregistre-le d'abord avec `make s2-acte ID=ACTE-2026-0042` (l'identifiant est obligatoire) | le JSON de l'acte : commune, date, empreinte, statut, aucune donnée personnelle. Si l'acte n'existe pas : `L'acte … n'existe pas` et le rappel de le créer |
| `make s2-arreter` | Arrête la passerelle, la supervision et le réseau | `OK : tout est arrêté.` |

### 7.2 Partie 1 — éprouver Raft et SmartBFT (fiche `fiche-observations.md`)

Ici, pas de commande toute faite : l'expérience **est** de provoquer des pannes à la main et d'observer. Commandes utilisées (dans un terminal, depuis `lab-s2/`) :

```bash
make s2-raft s2-chaincode s2-acte s2-leader       # réseau prêt, leader connu
docker stop orderer3.example.com                   # arrêter le leader (remplace par le tien)
make s2-acte                                       # juste après : erreur ; 10 s plus tard : VALID
docker stop orderer2.example.com                   # arrêter un 2e nœud : plus de majorité
make s2-acte                                       # timed out, ou no Raft leader
make s2-lire ID=ACTE-2026-0001                     # les lectures marchent toujours
docker start orderer2.example.com orderer3.example.com   # relancer
docker network disconnect fabric_test orderer3.example.com   # (BFT) isoler un nœud sans l'arrêter
docker network connect fabric_test orderer3.example.com
docker logs orderer.example.com 2>&1 | grep "leader changed"   # lire les journaux
```

Ce qu'on a mesuré (détails, heures et messages dans la fiche) :
- **Raft, 3 nœuds** : leader arrêté → nouveau leader en **≈ 8,5 s** (l'élection prend 5 ms, le reste est l'attente du délai d'élection). Deux nœuds arrêtés → `timed out` (l'ancien leader a accepté sans savoir qu'il avait perdu sa majorité : **sort inconnu**) ou `no Raft leader` (refus immédiat). Les lectures marchent. Après relance, l'acte « timed out » **n'existe pas**.
- **SmartBFT, 4 nœuds** : 1 nœud arrêté → tout passe ; 2 arrêtés → `timed out` ; retour à la normale ≈ 63 s (changement de vue). L'acte « timed out » **existe** cette fois. Un nœud isolé ne bloque rien et rattrape son retard à la reconnexion.

**La leçon** : un `timeout` n'est pas un échec, c'est un résultat **inconnu**. Un client correct relit l'acte avant de le resoumettre.

### 7.3 Partie 2 — le parcours complet, étape par étape

Chaque étape dit **quoi taper**, **ce que ça fait**, **ce que tu dois voir**, et **pourquoi**.

#### Étape 1 — Préparer le réseau piégé

```bash
make s2-raft s2-chaincode s2-piege
```
- **Ce que ça fait** : `s2-piege` lance `preparer-partie2.sh`, qui reconfigure volontairement mal le réseau, comme l'aurait laissé une « équipe précédente ».
- **Tu dois voir** : `[1/5] F1 — …` jusqu'à `[5/5] …` puis `Réseau piégé prêt. Bonne chasse.`
- **Pourquoi ne pas lire le script** : le guide le demande ; un auditeur découvre l'infrastructure, il ne lit pas la liste des pièges. (Je l'ai seulement inspecté pour vérifier qu'il ne touchait rien hors du lab.)

#### Étape 2 — La chasse (à la main, c'est le cœur de l'audit)

Les 5 questions du guide (§7.2), avec la commande qui révèle chaque faille. Tape-les depuis `lab-s2/` après `source env-org1.sh` :

| # | Faille | La commande qui la révèle | Ce qu'on voit |
|---|---|---|---|
| 1 | Politique d'endossement **OR** | `peer lifecycle chaincode querycommitted -C etatcivil -n etatcivil --output json \| jq -r .validation_parameter \| base64 -d > p.pb` puis `configtxlator proto_decode --input p.pb --type protos.ApplicationPolicy --output p.json && jq -c .signature_policy.rule p.json` | `"n":1` = une seule organisation suffit |
| 2 | **CouchDB** ouverte avec `admin/adminpw` | `docker ps` puis `curl http://admin:adminpw@localhost:5984/_all_dbs` | `0.0.0.0:5984`, la liste des bases |
| 3 | **Clé privée de l'admin Org1 dans Git** | `cd config-reseau && git log --stat`, puis `git show 6a99c63:secrets/admin-org1/cle-privee.pem` | la clé « supprimée » est restituée |
| 4 | Ports d'**administration** exposés | `docker ps --format 'table {{.Names}}\t{{.Ports}}'` | `0.0.0.0:7053`, `0.0.0.0:9443`… |
| 5 | Certificat de la passerelle de **48 h** | `openssl x509 -in <cert passerelle> -noout -enddate` | `notAfter` dans 2 jours |
| 6 | **Passerelle** HTTP sans authentification | `lsof -iTCP:8080 -sTCP:LISTEN` puis `curl http://localhost:8080/acte/…` | `*:8080`, l'acte sans rien demander |
| 7 | **Identité admin partagée** | `openssl x509 -in cert.pem -noout -pubkey \| openssl sha256` pour Amina, Kossi, Admin@org1 | trois empreintes identiques |
| 8 | **`/logspec` modifiable** | `curl -X PUT -d '{"spec":"fatal"}' http://localhost:9444/logspec` (remettre `info` ensuite) | `HTTP 204` : journaux rendus muets |

Sur macOS : `configtxlator … | jq` échoue (`open /dev/stdout: permission denied`) ; utilise `--output fichier.json`, puis `jq` sur le fichier.

#### Étape 3 — Le constat chiffré

```bash
make s2-preuves
```
- **Ce que ça fait** : `verifier-durcissement.sh` **refait l'attaque** de chaque faille (lire CouchDB, lire les métriques en HTTP, écrire `/logspec`, appeler la passerelle sans jeton, décoder la politique…). Une ligne par contrôle.
- **Tu dois voir, sur le réseau piégé** : beaucoup de `ÉCHEC` — c'est normal, c'est le **constat**. Sortie réelle :
```
Faille 1 — politique d'endossement
  ÉCHEC règle « 1 parmi 2 » (attendu 2 = AND ; si 1 : make s2-politique-and)
Faille 2 — CouchDB
  ÉCHEC CouchDB de l'Org1 injoignable depuis la machine (port 5984)
…
Faille 8 — service d'opérations (on refait l'attaque : lire en HTTP, écrire /logspec)
  ÉCHEC PUT /logspec refusé en HTTP (réponse : 204 ; 204 = accepté = faille)
Bilan : 1 OK, 9 ÉCHEC
```
(Le seul OK : « une transaction passe ». Le contrôle du HTTPS est sauté tant que le service est en HTTP clair.)

#### Étape 4 — Corriger

```bash
make s2-politique-and     # faille 1
make s2-durcir            # failles 2, 4, 8
make s2-passerelle        # failles 5, 6
```

**`make s2-politique-and`** — redéploie le chaincode en version 1.2 avec la politique par défaut `AND('Org1MSP.peer','Org2MSP.peer')`. Tu dois voir `Version: 1.2, Sequence: 3 … Approvals: [Org1MSP: true, Org2MSP: true]`. Pourquoi une nouvelle version : dans Fabric, on ne modifie pas une définition engagée ; on en engage une nouvelle, approuvée par les deux organisations.

**`make s2-durcir`** — lance `durcissement/durcir-et-verifier.sh`, en 5 étapes affichées :
1. crée `durcissement/.env` (identifiants CouchDB aléatoires, droits 600, jamais affichés, jamais dans Git) s'il n'existe pas ;
2. vérifie la syntaxe de `durci.yaml` (`appliquer.sh --voir`) ;
3. applique la surcharge : Docker recrée les conteneurs concernés ;
4. attend 45 s que les pairs reconstruisent leur état, et relance un pair s'il s'est arrêté (il peut démarrer avant que CouchDB ait créé le nouveau compte : `401 Name or password is incorrect`) ;
5. **vérifie que le réseau marche encore** : `OK : une transaction passe toujours.` (une correction qui casse le service n'en est pas une).

Ce que contient `durci.yaml` (à savoir expliquer) : une **surcharge Docker Compose** qui s'ajoute aux fichiers du réseau sans les modifier. `ports: !override` garde publics les ports de service (7050, 7051…) et met administration, opérations et AC sur `127.0.0.1` ; `ports: !reset []` ne publie plus CouchDB ; les identifiants viennent de `.env` ; les variables `*_OPERATIONS_TLS_*` mettent le service d'opérations en **TLS mutuel** (le client doit présenter un certificat de l'AC de l'organisation).

**`make s2-passerelle`** — lance `passerelle/securiser.sh` : crée l'identité `passerelle-v2` à l'AC de l'Org1 (1 an au lieu de 48 h ; secret d'inscription jamais affiché ; un seul enrôlement autorisé), un certificat HTTPS et un jeton (droits 600), puis relance la passerelle sur `127.0.0.1` en HTTPS avec jeton. Tu dois voir :
```
   écoute sur : 127.0.0.1:8080
   OK : HTTP clair refusé
   /acte sans jeton : {"erreur": "authentification requise"}
   /acte avec jeton : {"docType": "acte", "id": "ACTE-2026-0001", …
```
(`/sante` reste ouvert sans jeton : c'est une page « je suis vivant », sans donnée.)

**Failles 3 et 7** (clé admin dans Git, identité partagée) : une clé qui a fuité **se révoque** ; nettoyer Git ne suffit pas (toutes les copies du dépôt la contiennent). La procédure est celle du défi (étape 7), appliquée à `org1admin`, avec des identités individuelles pour Amina et Kossi ; elle est décrite dans le rapport. Elle n'est pas automatisée, car elle remplace l'identité administrateur utilisée par tous les scripts du lab.

#### Étape 5 — La preuve des corrections

```bash
make s2-preuves
```
Tu dois voir **11 OK, 0 ÉCHEC** (sortie réelle ; 12 OK si la supervision tourne déjà, avec la ligne « métriques accordées AVEC le certificat supervision ») :
```
  OK    règle « 2 parmi 2 » (attendu 2 = AND …)
  OK    CouchDB de l'Org1 injoignable depuis la machine (port 5984)
  OK    CouchDB de l'Org2 injoignable depuis la machine (port 7984)
  OK    aucun port d'administration publié sur 0.0.0.0
  OK    métriques du pair illisibles en HTTP clair
  OK    PUT /logspec refusé en HTTP (réponse : 400 ; 204 = accepté = faille)
  OK    HTTPS sans certificat client refusé
  OK    la passerelle n'écoute que sur 127.0.0.1
  OK    HTTP clair refusé
  OK    requête sans jeton refusée
  OK    une transaction passe (./acte.sh enregistrer)
Bilan : 11 OK, 0 ÉCHEC
```
C'est exactement la logique demandée par le guide : **la commande qui démontrait la faille doit maintenant échouer**, et le réseau doit marcher.

#### Étape 6 — Superviser

```bash
make s2-supervision
```
- **Ce que ça fait** (`surveillance/demarrer.sh`) : vérifie que le TLS mutuel est actif (sinon : « lance d'abord make s2-durcir ») ; crée les identités `supervision` (un certificat client par AC) ; crée le mot de passe Grafana dans `surveillance/.grafana-mdp` ; démarre Prometheus, blackbox exporter et Grafana ; attend 20 s et affiche l'état des cibles.
- **Tu dois voir** : toutes les cibles `UP`, sauf `DOWN ordonnanceurs orderer4.example.com:9448` (normal en Raft : il est arrêté).
- **Pourquoi l'ordre compte** : `prometheus.yml` lit les services d'opérations en HTTPS avec certificat client. Sans le durcissement, il n'y a pas de HTTPS, et les cibles tombent.
- **Ouvrir** : Prometheus `http://localhost:9090` (Status › Targets, Alerts) ; Grafana `http://localhost:3000`, compte `admin`, mot de passe : `cat lab-s2/surveillance/.grafana-mdp`.

#### Étape 7 — Déclencher les alertes et les photographier

```bash
make s2-acte; make s2-acte; make s2-acte    # (facultatif) un peu d'activité, pour avoir des courbes
make s2-captures                            # ou make s2-alertes pour déclencher sans photographier
```
**Ce que fait `captures.sh`, étape par étape** (≈ 2 min) :
1. `docker stop orderer2.example.com` → l'alerte **OrdonnanceurInjoignable** part après 30 s ;
2. 6 appels `AnnulerActe` au nom de l'Org1 (fonction réservée à l'Org2) → 6 refus → l'alerte **EchecsDEndossement** (> 3 refus en 5 min). Rien n'est modifié dans le registre : on prouve sans détruire ;
3. interroge l'API de Prometheus toutes les 10 s jusqu'à voir les **2 alertes FIRING** ;
4. photographie Prometheus (pages Alerts et Targets) avec **Chrome sans fenêtre** (`--headless`) — pas de mot de passe sur Prometheus ;
5. pour Grafana, qui demande un mot de passe : l'ouvre **en lecture seule (Viewer) pendant ≈ 20 s** avec la surcharge `surveillance/grafana-anonyme-temporaire.yaml`, photographie, relance Grafana normalement, et **prouve que c'est refermé** (`HTTP 401` sans connexion) ;
6. relance orderer2.

**Tu dois voir** (sortie réelle) :
```
   12:26:39 : 2 alerte(s) FIRING
   OrdonnanceurInjoignable : firing (orderer2.example.com:9446)
   EchecsDEndossement : firing (peer0.org1.example.com:9444)
   photo : …/captures/prometheus-alertes.png
   photo : …/captures/prometheus-cibles.png
   photo : …/captures/grafana-tableau.png
   OK : accès anonyme refermé (HTTP 401 sans connexion)
```
Les photos vont dans `lab-s2/captures/` (celles du rapport sont remplacées). Pour essayer sans les écraser : `DOSSIER=/tmp/essai make s2-captures`. **Ouvre toujours les images** avant de les utiliser : une capture ne prouve que ce qu'on y voit. La présentation « Comment j'ai fait les captures » détaille cette étape.

#### Étape 8 — Le défi : révoquer une identité dans le canal

```bash
make s2-defi
```
**Ce que fait `defi-revocation.sh`** (guide §10), chaque étape expliquée à l'écran :
- **10.1** l'identité `agent-compromis` écrit un acte → `VALID` (le problème) ;
- **10.2.1** `fabric-ca-client revoke` révoque son certificat dans l'AC, `gencrl` produit la **CRL** (liste des certificats révoqués, signée par l'AC) ; le script vérifie que la CRL est lisible ;
- **10.2.2** récupère la configuration du canal (`peer channel fetch config`) et la traduit en JSON (`configtxlator`) ;
- **10.2.3** ajoute la CRL au MSP de l'Org1 (`jq`) ;
- **10.2.4** calcule la différence (`compute_update`) et l'emballe dans une enveloppe ;
- **10.2.5** lit qui doit signer : `mod_policy : Admins`, règle `{"n_out_of":{"n":1,…}}` = **une** signature d'un admin de l'Org1 ; soumet (`peer channel update`) ;
- **10.2.6** vérifie.

**Tu dois voir à la fin** (sortie réelle) :
```
   agent-compromis : Error: … access denied: channel [etatcivil] creator org [Org1MSP]
   journal du pair : The certificate has been revoked
   autre identité de l'Org1 (./acte.sh) : status (VALID)
```
**Pourquoi révoquer dans l'AC ne suffit pas** : les pairs ne consultent pas l'AC à chaque transaction ; ils vérifient les identités avec la configuration du canal. Le script se relance sans risque (si c'est déjà fait, il le dit et revérifie).

#### Étape 9 — Fin de séance

```bash
make s2-arreter
```
Arrête la passerelle, la supervision (`docker compose down -v`) et le réseau (`reseau.sh bas`). Tu dois voir `OK : tout est arrêté.` Le réseau, ses certificats et ses identités sont effacés ; les rapports, eux, gardent tout ce qu'il fallait (heures, sorties, captures).

---

## 8. Lire la sortie d'un test

**pytest (Python)** : un point `.` par test réussi, `F` par test échoué. La dernière ligne résume : `18 passed in 0.79s` ; ou `1 failed, 17 passed`, et au-dessus le détail de l'échec : la ligne fautive, la valeur obtenue et la valeur attendue (`assert 0.15 == 0.154 ± 0.0005`).

**go test (Go)** : avec `-v`, une ligne `--- PASS: NomDuTest` ou `--- FAIL: NomDuTest` par test. Un échec est précédé de la ligne `fichier_test.go:NN: message` qui dit **ce que le test a constaté**. La dernière ligne : `ok etatcivil/etatcivil` (tout passe) ou `FAIL`.

**Les scripts S2** : `OK` en vert, `ÉCHEC` en rouge, une ligne `Bilan : N OK, M ÉCHEC`. Un `make` qui échoue s'arrête et affiche `make: *** [nom] Error 1` : remonte de quelques lignes pour lire la vraie raison.

---

## 9. Git : enregistrer et pousser ton travail

```bash
git status            # ce qui a changé
make secrets          # doit dire « OK : aucune clé privée dans les fichiers suivis par Git »
git add -A            # tout préparer (le .gitignore exclut les secrets)
git commit -m "Lab S2 : …"
git push              # vers GitHub, avec ta clé SSH github-perso
```

Particularités de ton dépôt :
- Le remote utilise ta clé SSH perso : `git@github-perso:JacobGomez325/blockchain-tp.git` (l'alias `github-perso` est dans `~/.ssh/config`).
- Le dépôt GitHub a été créé en **SHA-256** ; le dépôt local a été converti dans ce format. Si un jour `git push` dit `the receiving end does not support this repository's hash algorithm`, c'est un décalage de format entre les deux dépôts.
- `make secrets` avant chaque commit : une clé poussée sur GitHub est compromise, même supprimée ensuite (c'est la faille 3 du lab S2).

---

## 10. Dépannage

| Symptôme | Cause | Remède |
|---|---|---|
| `make: *** No rule to make target` | Faute de frappe, ou pas dans le dossier du projet | `cd` dans le dossier ; `make` pour la liste |
| `ModuleNotFoundError: simpy` (ou networkx…) | `.venv` absent | `make installer` |
| `operation not permitted: ./reseau.sh` | Quarantaine macOS | `xattr -dr com.apple.quarantine lab-s2` |
| `declare: -A: invalid option` / `timeout: command not found` | Commande tapée à la main sans `make` | Passe par `make`, ou `source commun/env-mac.sh` |
| `peer: command not found` | Fabric pas installé | `make installer-fabric` |
| `Cannot connect to the Docker daemon` | Docker Desktop fermé | Le lancer, attendre « Engine running » |
| `bind: address already in use` (7050, 7051…) | Ancien réseau encore lancé | `make s2-arreter`, puis recommencer |
| `Status: 405` / `channel already exists` | Canal déjà créé | `make s2-arreter`, puis `make s2-raft` |
| `SERVICE_UNAVAILABLE -- no Raft leader` | Moins de 2 ordonnanceurs Raft sur 3 | Relancer un ordonnanceur, attendre ~10 s |
| `timed out waiting for txid` | Pas de quorum (BFT) ou changement de vue. Cas réel : première transaction après une longue inactivité (Mac en veille) sur un réseau SmartBFT : les connexions entre ordonnanceurs étaient mortes (`Failed sending to 1: EOF`), les suiveurs se plaignent du leader (`Heartbeat timeout … complaining about leader`), puis changement de vue | Attendre environ 1 minute et réessayer. **Les actes « timed out » ne sont pas perdus** : ils ont été inscrits après le changement de vue (vérifie avec `make s2-lire ID=…`). Vérifier : `make s2-leader` (la vue a changé) et `make s2-etat` (mêmes hauteurs) |
| `make s2-supervision` : « le service d'opérations n'est pas en TLS mutuel » | Durcissement pas appliqué | `make s2-durcir` d'abord |
| Cibles Prometheus des pairs `DOWN` après un nouveau `make s2-raft` | Les certificats `supervision` venaient des AC de l'ancien réseau | `make s2-supervision` : il les vérifie contre les AC actuelles et les refait si besoin |
| `make s2-captures` : « Prometheus ne répond pas » | Supervision pas démarrée | `make s2-supervision` d'abord |
| `make s2-defi` : « agent-compromis absent » | Réseau pas piégé | `make s2-piege` d'abord |
| `make s2-lire` : « L'acte … n'existe pas » | Tu lis un identifiant jamais enregistré (les identifiants des exemples n'existent pas tant qu'on ne les a pas créés) | `make s2-acte ID=…` puis `make s2-lire ID=…` ; si un `timed out` a précédé, attendre 1 minute |
| `make s2-leader` : « Le réseau ne tourne pas » | Réseau arrêté | `make s2-raft` (ou `make s2-bft`) |
| `make s2-leader` affiche des rôles `leader` / `follower` au lieu de « Raft leader changed » | Le réseau est en SmartBFT : le consensus BFT n'écrit pas les mêmes lignes que Raft | Normal : lis `current leader: N` (le nœud N est leader de la vue) |
| Les courbes Grafana sont presque vides | La supervision vient de démarrer | Fais quelques `make s2-acte`, attends quelques minutes |
| `configtxlator … open /dev/stdout: permission denied` | Particularité macOS | `--output fichier.json` puis `jq` sur le fichier |
| `ÉCHEC Mémoire 0 Go` dans `make verifier` | Le script lit la mémoire façon Linux | À ignorer sur Mac |
| Un test Go passe ou échoue selon l'ordre | État global partagé (c'est le défaut V7 !) | `go test -run NomDuTest -count=1` |

---

## 11. Questions probables de l'enseignant

Prépare une réponse courte, avec un chiffre mesuré, pour chacune.

**S1**
- *Pourquoi un bloc plus rapide augmente-t-il les forks ?* La probabilité dépend de d/T ; à d = 10 s, passer de T = 600 s à 60 s multiplie les forks par 9 (0,017 → 0,147).
- *Pourquoi Fabric n'a-t-il pas de forks ?* Un seul leader propose, un quorum valide ; pas de production concurrente.
- *Pourquoi Nakamoto sous-estime-t-il le risque ?* Il modélise l'avance de l'attaquant par une loi de Poisson ; la réalité est une binomiale négative. q = 0,25, z = 6 : 5 % annoncé, 6,9 % réel.
- *Le fork à n = 4 avec 2 byzantins ?* Quorum 3 ; deux quorums ont 2 membres communs ; si ces deux-là mentent, plus aucun honnête ne bloque le second bloc.
- *Pourquoi Sybil échoue dans Fabric ?* Les identités sont des certificats délivrés par l'AC d'une organisation membre et vérifiés par le MSP du canal.

**S2**
- *Combien d'ordonnanceurs pour tolérer 2 pannes ?* Raft 5 (2f + 1), SmartBFT 7 (3f + 1) ; BFT doit aussi résister aux menteurs.
- *Que deviennent les transactions pendant l'arrêt ?* Refusées, perdues ou inscrites plus tard selon le cas : observé les trois. Un timeout = résultat inconnu.
- *Comment prouvez-vous qu'une correction marche ?* La commande qui démontrait la faille échoue maintenant (`make s2-preuves` : 9 ÉCHEC avant, 11 OK après), et une transaction passe toujours.
- *Pourquoi ne pas supprimer la clé de l'historique Git ?* Toutes les copies existantes la contiennent : elle est compromise, il faut la révoquer et la remplacer.
- *Pourquoi `/logspec` est-il dangereux ?* Un attaquant rend les journaux muets avant d'agir, sans rien casser, et le changement n'est pas journalisé.
- *Comment avez-vous photographié Grafana sans écrire le mot de passe ?* Accès anonyme en lecture seule pendant ~20 s, sur 127.0.0.1 uniquement, puis retour à la configuration normale prouvé par un HTTP 401.
- *Combien de signatures pour la mise à jour du canal ?* Une : `mod_policy` = Admins de l'Org1, règle « 1 parmi les admins Org1 ». Si l'admin compromis est celui de l'Org1, l'attaquant peut faire de même ; d'où l'intérêt d'une politique à plusieurs signatures.

**S3**
- *Pourquoi gosec ne trouve-t-il rien ?* Il cherche les défauts d'un programme Go ordinaire ; il ne sait pas qu'une map ou une variable globale est grave dans un chaincode.
- *Pourquoi un test qui passe avant la correction ne prouve rien ?* Il ne teste pas le défaut. Preuve = rouge avant (`make s3-preuves-rouges`), vert après (`make s3-go`).
- *Pourquoi une requête riche est-elle dangereuse dans une écriture ?* Fabric ne revérifie pas son résultat à la validation ; une lecture par clé est revérifiée (MVCC).
- *Empreinte ou collection privée pour les noms ?* La collection privée garde la donnée utilisable et purgeable ; une empreinte de donnée à faible entropie se retrouve par essais.
- *Pourquoi `verifier.py` n'importe pas `arbre.py` ?* Le client d'un journal n'a pas toutes les entrées ; il ne dépend que de la preuve.

---

## 12. Petit glossaire

| Terme | Sens |
|---|---|
| **AC** (autorité de certification) | Délivre et révoque les certificats d'une organisation (`fabric-ca`). |
| **Byzantin** | Nœud qui ment ou se comporte arbitrairement (pire qu'une panne). |
| **Chaincode** | Le contrat intelligent de Fabric (ici en Go). |
| **Champ transitoire** | Données envoyées au pair pour l'exécution mais **pas** inscrites dans le bloc. |
| **Chrome sans fenêtre** (headless) | Chrome lancé depuis le terminal, sans fenêtre, pour photographier une page. |
| **Clé composite** | Clé construite à partir de plusieurs valeurs (`CreateCompositeKey`), utile comme index. |
| **Collection privée** | Données partagées seulement entre certaines organisations ; seul leur hash va dans le bloc. |
| **CRL** | Liste des certificats révoqués, publiée dans la configuration du canal. |
| **Endossement** | Exécution et signature d'une transaction par des pairs avant ordonnancement. |
| **Finalité** | Le moment où un bloc ne peut plus être annulé (probabiliste ou immédiate). |
| **Makefile / cible** | Fichier de recettes lu par `make` ; une cible = une recette (`make s1-tests`). |
| **MSP** | Définition d'une organisation dans le canal : ses AC, ses rôles, sa CRL. |
| **MVCC** | Contrôle à la validation : ce que la transaction a lu n'a pas changé depuis l'endossement. |
| **Quorum** | Nombre minimal de votes pour décider (majorité en Raft, 2f + 1 en BFT). |
| **STRIDE** | Grille de menaces : Spoofing, Tampering, Repudiation, Information disclosure, Denial of service, Elevation of privilege. |
| **Surcharge Docker Compose** | Fichier qui modifie la configuration d'autres fichiers Compose sans les toucher (`durci.yaml`). |
| **TLS mutuel** | Le serveur **et** le client présentent un certificat. |
| **Vue / changement de vue** | En BFT, la période d'un leader ; on change de vue pour remplacer un leader défaillant. |

---

## 13. Annexe : toutes les commandes `make`

| Commande | Script ou outil appelé | Durée |
|---|---|---|
| `make` / `make aide` | — (lit le `Makefile`) | immédiat |
| `make installer` | `python3 -m venv`, `pip`, `go install gosec` | 1-3 min |
| `make installer-fabric` | `commun/installer-fabric.sh` | 15-30 min |
| `make verifier` | `commun/verifier-env.sh sr` | 10 s |
| `make tests` | `s1-tests` + `s3-tests` | ≈ 1 min |
| `make s1-tests` / `s1-socle` / `s1-approfondissement` / `s1-defi` | `pytest` | quelques s |
| `make s1-notebook` | `jupyter nbconvert --execute` | ≈ 45 s |
| `make s1-jupyter` | `jupyter lab` | jusqu'à `Ctrl+C` |
| `make s1-pdf` | `lab-s1/faire-pdf.py` + Chrome | quelques s |
| `make s3-tests` / `s3-go` / `s3-journal` | `go test`, `pytest` | ≈ 10 s |
| `make s3-preuves-rouges` | `go test` sur `chaincode-origine/` | ≈ 5 s |
| `make s3-outils` | `gosec`, `semgrep` | ≈ 30 s |
| `make s2-raft` / `s2-bft` | `lab-s2/reseau.sh` | ≈ 1 min |
| `make s2-chaincode` / `s2-politique-and` | `lab-s2/reseau.sh chaincode` | ≈ 1 min |
| `make s2-etat` | `lab-s2/reseau.sh etat` | quelques s |
| `make s2-leader` | `lab-s2/leader.sh` (Raft : `reseau.sh leader`) | quelques s |
| `make s2-acte` | `lab-s2/acte.sh enregistrer` | ≈ 2 s |
| `make s2-lire` | `lab-s2/lire.sh` (lit le message d'erreur du pair, que `acte.sh lire` cache) | quelques s |
| `make s2-piege` | `lab-s2/preparer-partie2.sh` | ≈ 1 min |
| `make s2-preuves` | `lab-s2/verifier-durcissement.sh` | ≈ 15 s |
| `make s2-durcir` | `lab-s2/durcissement/durcir-et-verifier.sh` (+ `appliquer.sh`, `durci.yaml`) | ≈ 1 min 30 |
| `make s2-passerelle` | `lab-s2/passerelle/securiser.sh` | ≈ 10 s |
| `make s2-supervision` | `lab-s2/surveillance/demarrer.sh` (+ `securite/inscrire-supervision.sh`) | ≈ 40 s |
| `make s2-alertes` / `s2-captures` | `lab-s2/captures.sh` (+ `surveillance/grafana-anonyme-temporaire.yaml`) | ≈ 2 min |
| `make s2-defi` | `lab-s2/defi-revocation.sh` | ≈ 20 s |
| `make s2-arreter` | `reseau.sh bas`, `docker compose down -v` | ≈ 30 s |
| `make secrets` | `git ls-files` + `grep` | immédiat |
| `make nettoyer` | `find … rm -rf` (caches) | immédiat |

Pour voir ce qu'une recette lancerait sans rien exécuter : `make -n <nom>`.
