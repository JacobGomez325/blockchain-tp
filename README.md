# Labs S1 · S2 · S3 — Introduction et sécurité de la blockchain

Travaux pratiques du cours « Introduction et sécurité de la blockchain » (Master 2, ESGIS Bénin, parcours SI/SRC).
Trois labs complets, jusqu'au palier **défi** : attaques de consensus en simulation, audit et durcissement d'un réseau Hyperledger Fabric, audit d'un chaincode.

**Auteur :** GOMEZ Jacob · **Environnement :** macOS, Docker Desktop, Python 3.14, Go 1.27, Fabric 3.1.5

> Le but de ce dépôt est pédagogique : le « réseau piégé » du lab S2 et le chaincode du lab S3 contiennent des failles **volontaires**, fournies par le cours, que l'on cherche, prouve et corrige. Aucune donnée réelle, aucune valeur monétaire.

## Les trois labs

| Lab | Sujet | Ce qui est livré | Vérification |
|---|---|---|---|
| **S1** | Attaques de consensus en simulation : forks, réécriture d'historique, PBFT, rétention de blocs, Sybil et éclipse | `simulateur.py` (7 fonctions), notebook exécuté avec 4 graphiques, page d'analyse en PDF | `make s1-tests` → 18 passed |
| **S2** | Réseau Fabric réel : pannes Raft et SmartBFT, chasse à 8 failles de configuration, durcissement, supervision Prometheus et Grafana, révocation d'une identité dans le canal | Fiche d'observations, rapport d'audit avec captures, `durci.yaml` | `make s2-preuves` → 11 OK |
| **S3** | Audit d'un chaincode Go (7 défauts prouvés par des tests rouges puis verts), journal transparent de Merkle, règles semgrep | Chaincode corrigé et ses tests, tableau des défauts, vérificateur de preuves | `make s3-tests` → 14 PASS + 10 passed |

## Démarrage rapide

Prérequis : macOS avec [Homebrew](https://brew.sh), Docker Desktop (8 Go de mémoire pour le lab S2) et Google Chrome.

```bash
brew install go bash coreutils jq git
git clone git@github-perso:JacobGomez325/blockchain-tp.git && cd blockchain-tp
make installer            # environnement Python et gosec
make tests                # tous les tests des labs S1 et S3, environ 1 minute
```

Pour le lab S2 (réseau Fabric, environ 3 Go à télécharger la première fois) :

```bash
make installer-fabric                          # une seule fois
make s2-raft s2-chaincode s2-piege             # réseau Raft, contrat, réseau piégé
make s2-preuves                                # le constat : les failles apparaissent en ÉCHEC
make s2-politique-and s2-durcir s2-passerelle  # les corrections
make s2-preuves                                # la preuve : tout est en OK
make s2-supervision s2-captures s2-defi        # supervision, alertes photographiées, révocation
make s2-arreter                                # tout arrêter
```

`make` sans argument affiche la liste complète des commandes. Le `Makefile` règle lui-même les chemins des outils : rien à configurer dans le terminal.

## Organisation du dépôt

```
Makefile                 toutes les commandes du projet
GUIDE-JACOB.md           manuel détaillé : explications, sorties attendues, dépannage, questions d'oral
LISEZMOI.md              présentation du kit du cours
commun/                  installation de Fabric, vérification de l'environnement, dépendances Python
lab-s1/                  simulateur, tests, notebook, analyse (md + pdf), figures
lab-s2/
  reseau.sh, acte.sh     démarrer le réseau, enregistrer et lire des actes (fournis)
  durcissement/          durci.yaml (la surcharge de durcissement) et son script
  surveillance/          Prometheus, Grafana, alertes
  passerelle/            la passerelle de consultation et son script de sécurisation
  captures/              captures Prometheus et Grafana du rapport
  fiche-observations.md  partie 1 : pannes Raft et SmartBFT
  modele-rapport-audit.md  partie 2 : rapport d'audit
lab-s3/
  chaincode/             contrat corrigé (v2.1), tests d'audit, collection privée
  chaincode-origine/     contrat d'origine, conservé pour prouver les défauts
  journal/               vérificateur de journal transparent (preuves de Merkle)
  regles-semgrep/        règles fournies et règles du défi
  tableau-defauts.md     les 7 défauts : cause, conséquence, correction, test
```

## Documentation

- **[GUIDE-JACOB.md](GUIDE-JACOB.md)** : le manuel complet. Les notions de base, chaque commande `make` avec ce qu'elle fait et ce qu'on doit voir, le détail de chaque lab, la lecture d'une sortie de test, le dépannage, les questions probables à l'oral.
- **Guides officiels** : `Guide_Lab_S1_…pdf`, `Guide_Lab_S2_…pdf`, `Guide_Lab_S3_…pdf` et le support de cours, fournis par l'enseignant.
- **Rapports** : [fiche S2](lab-s2/fiche-observations.md), [rapport d'audit S2](lab-s2/modele-rapport-audit.md), [tableau des défauts S3](lab-s3/tableau-defauts.md), [analyse S1](lab-s1/analyse-s1.pdf).

## Sécurité du dépôt

Ce dépôt traite de sécurité, donc il en applique les règles :
- aucun secret n'est versionné : mot de passe CouchDB, mot de passe Grafana, jeton et clé TLS de la passerelle, certificats de supervision sont créés localement par les scripts et exclus par `.gitignore` ;
- le dossier piégé `lab-s2/config-reseau/`, qui contient une clé privée d'administrateur laissée par le scénario, n'est jamais versionné ;
- `make secrets` vérifie, avant chaque commit, qu'aucune clé privée n'est suivie par Git.

## Documents du cours

Les guides PDF et le support de cours sont la propriété de leur auteur (A. Charbel Atihou) et sont fournis dans le cadre de la formation ; ne pas les rediffuser. Si le dépôt devient public, retirer ces PDF.
