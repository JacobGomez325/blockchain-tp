# Cours « Introduction et sécurité de la blockchain » — kit des labs

> **GOMEZ Jacob** : commencer par [GUIDE-JACOB.md](GUIDE-JACOB.md) (état d'avancement, commandes, explications). Toutes les commandes passent par `make` : tape `make` pour la liste, `make tests` pour tous les tests S1 et S3.

Décompressez ce kit dans `~/cours-blockchain`, puis suivez **l'étape 0 du guide de votre lab** :
Option A (votre PC, avec ou sans Docker) ou Option B (le VPS du cours, où tout est déjà installé).

| Dossier | Contenu |
|---|---|
| `commun/` | Installation de Fabric (`installer-fabric.sh`), vérification (`verifier-env.sh ia` ou `sr`), variables de la CLI `peer`, bibliothèques Python, image Docker Jupyter |
| `lab-a1/`, `lab-a2/`, `lab-a3/` | Parcours IA/AL : mini-registre Python, traçabilité sur Fabric, provenance des modèles d'IA |
| `lab-s1/`, `lab-s2/`, `lab-s3/` | Parcours SI/SRC : attaques de consensus, réseau Fabric éprouvé et durci, audit de chaincode et preuves |

Après l'installation de Fabric, le dossier `fabric-samples/` se trouve à côté des dossiers des labs.
Travaillez dans Git, et poussez régulièrement.
