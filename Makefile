# =============================================================================
#  Labs S1 · S2 · S3 — « Introduction et sécurité de la blockchain »
#  Toutes les commandes du projet en une ligne : tape « make » pour la liste.
#
#  Rien à « sourcer » avant : ce Makefile règle lui-même le PATH
#  (bash 5 et coreutils de Homebrew, binaires Fabric, gosec, environnement Python .venv).
# =============================================================================

SHELL        := /bin/bash
.SHELLFLAGS  := -eu -o pipefail -c
.DEFAULT_GOAL := aide
MAKEFLAGS    += --no-print-directory

RACINE := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
VENV   := $(RACINE)/.venv
PY     := $(VENV)/bin/python
CHROME ?= /Applications/Google Chrome.app/Contents/MacOS/Google Chrome
export PATH := $(RACINE)/.outils:$(VENV)/bin:/opt/homebrew/bin:$(RACINE)/fabric-samples/bin:$(HOME)/go/bin:$(PATH)

S1 := $(RACINE)/lab-s1
S2 := $(RACINE)/lab-s2
S3 := $(RACINE)/lab-s3

# Paramètres modifiables : make s2-acte ID=ACTE-2026-0042
ID      ?= ACTE-2026-$(shell date +%H%M%S)
VERSION ?= 1.2

.PHONY: aide installer installer-fabric verifier outils tests \
        s1-tests s1-socle s1-approfondissement s1-defi s1-notebook s1-jupyter s1-pdf \
        s3-tests s3-go s3-preuves-rouges s3-journal s3-outils \
        s2-raft s2-bft s2-chaincode s2-etat s2-leader s2-acte s2-lire s2-piege \
        s2-politique-and s2-durcir s2-passerelle s2-preuves s2-supervision s2-alertes \
        s2-captures s2-defi s2-arreter secrets nettoyer

##@ Aide
aide: ## Affiche cette liste de commandes
	@awk 'BEGIN{FS=":.*## "} \
	  /^##@/ {printf "\n\033[1m%s\033[0m\n", substr($$0,5); next} \
	  /^[a-z0-9-]+:.*## / {printf "  \033[36mmake %-22s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)
	@echo
	@echo "Exemples : make tests   ·   make s2-acte ID=ACTE-2026-0042   ·   make s2-lire ID=ACTE-2026-0042"

##@ Préparer le Mac (une fois)
installer: outils ## Crée l'environnement Python .venv et installe gosec
	@test -x "$(PY)" || python3 -m venv "$(VENV)"
	@"$(PY)" -m pip install -q --upgrade pip
	@"$(PY)" -m pip install -q -r commun/requirements-sr.txt markdown
	@command -v gosec >/dev/null || go install github.com/securego/gosec/v2/cmd/gosec@latest
	@echo "OK : .venv prêt, gosec installé. Pour le lab S2 : make installer-fabric"

installer-fabric: ## Lab S2 : installe Fabric 3.1.5 et ses images Docker (~3 Go, 15-30 min)
	bash commun/installer-fabric.sh

verifier: outils ## Vérifie l'environnement (la ligne « Mémoire 0 Go » est un faux problème sur Mac)
	-bash commun/verifier-env.sh sr

outils: $(RACINE)/.outils/timeout ## (interne) crée le raccourci « timeout » absent de macOS

$(RACINE)/.outils/timeout:
	@mkdir -p "$(RACINE)/.outils"
	@test -x /opt/homebrew/bin/gtimeout || { echo "ERREUR : brew install coreutils"; exit 1; }
	@ln -sf /opt/homebrew/bin/gtimeout "$@"

##@ Tous les tests sans réseau (S1 + S3)
tests: s1-tests s3-tests ## Lance tous les tests des labs S1 et S3 (environ 1 minute)
	@echo; echo "=== TOUS LES TESTS S1 ET S3 PASSENT ==="

##@ Lab S1 — attaques de consensus (Python)
s1-tests: ## Les 18 tests du simulateur (attendu : 18 passed)
	cd "$(S1)" && "$(PY)" -m pytest -q

s1-socle: ## Seulement les 14 tests du socle
	cd "$(S1)" && "$(PY)" -m pytest -q -m socle

s1-approfondissement: ## Seulement les 3 tests de l'approfondissement
	cd "$(S1)" && "$(PY)" -m pytest -q -m approfondissement

s1-defi: ## Seulement le test du défi
	cd "$(S1)" && "$(PY)" -m pytest -q -m defi

s1-notebook: ## Ré-exécute tout le notebook (graphiques et résultats recalculés, ~45 s)
	cd "$(S1)" && "$(VENV)/bin/jupyter" nbconvert --to notebook --execute --inplace lab-s1.ipynb
	@echo "OK : lab-s1/lab-s1.ipynb ré-exécuté"

s1-jupyter: ## Ouvre Jupyter Lab dans le navigateur (Ctrl+C deux fois pour arrêter)
	cd "$(S1)" && "$(VENV)/bin/jupyter" lab

s1-pdf: ## Regénère analyse-s1.pdf à partir de analyse-s1.md
	@cd "$(S1)" && "$(PY)" faire-pdf.py analyse-s1.md /tmp/analyse-s1.html
	@"$(CHROME)" --headless=new --disable-gpu --no-pdf-header-footer \
	  --print-to-pdf="$(S1)/analyse-s1.pdf" "file:///tmp/analyse-s1.html" 2>/dev/null
	@echo "OK : lab-s1/analyse-s1.pdf regénéré (vérifie qu'il tient sur une page)"

##@ Lab S3 — audit du chaincode et journal transparent
s3-tests: s3-go s3-journal ## Tous les tests S3 : Go (14) et Python (10)

s3-go: ## Tests Go du chaincode CORRIGÉ : 9 tests d'audit + 5 du prestataire, tous verts
	cd "$(S3)/chaincode" && go test ./... -count=1 -v | grep -E "^(--- |ok|FAIL)"

s3-preuves-rouges: ## Rejoue les 9 tests d'audit sur le code D'ORIGINE : ils doivent ÉCHOUER (c'est la preuve)
	@cd "$(S3)/chaincode-origine" && { go test ./... -count=1 -run TestV -v 2>&1 | grep -E "^(--- |    audit_test|FAIL|ok)" || true; }
	@echo "→ Attendu : 9 FAIL. Chaque ligne « audit_test.go:NN » dit quel défaut le test a montré."

s3-journal: ## Tests du vérificateur de journal transparent (attendu : 10 passed)
	cd "$(S3)/journal" && "$(PY)" -m pytest -q
	@cd "$(S3)/journal" && ! grep -n arbre verifier.py && echo "OK : verifier.py n'importe pas arbre.py"

s3-outils: ## gosec et semgrep sur le code d'origine puis sur le code corrigé
	@echo "== gosec, code corrigé (attendu : Issues 0)"
	@cd "$(S3)/chaincode" && gosec -quiet ./... && echo "   Issues : 0"
	@echo "== semgrep, règles FOURNIES, code d'origine (attendu : 1 résultat, time.Now)"
	@cd "$(S3)" && semgrep --config regles-semgrep/chaincode-base.yaml chaincode-origine --metrics=off --quiet --json \
	  | "$(PY)" -c "import json,sys;[print('  ',r['check_id'].split('.')[-1],'ligne',r['start']['line']) for r in json.load(sys.stdin)['results']]"
	@echo "== semgrep, TOUTES les règles (fournies + défi), code d'origine (attendu : 6 résultats)"
	@cd "$(S3)" && semgrep --config regles-semgrep/ chaincode-origine --metrics=off --quiet --json \
	  | "$(PY)" -c "import json,sys;[print('  ',r['check_id'].split('.')[-1],'ligne',r['start']['line']) for r in json.load(sys.stdin)['results']]"
	@echo "== semgrep, TOUTES les règles, code corrigé (attendu : 0 résultat)"
	@cd "$(S3)" && semgrep --config regles-semgrep/ chaincode --metrics=off --quiet --json \
	  | "$(PY)" -c "import json,sys;r=json.load(sys.stdin)['results'];print('  ',len(r),'résultat(s)')"

##@ Lab S2, partie 1 — réseau Fabric (Docker Desktop doit tourner)
s2-raft: outils ## Démarre le réseau Raft (3 ordonnanceurs) et crée le canal etatcivil (~1 min)
	"$(S2)/reseau.sh" raft

s2-bft: outils ## Démarre le réseau SmartBFT (4 ordonnanceurs) à la place
	"$(S2)/reseau.sh" bft

s2-chaincode: outils ## Déploie le chaincode etatcivil (politique AND, ~1 min)
	"$(S2)/reseau.sh" chaincode

s2-etat: outils ## Hauteur de la chaîne sur chaque ordonnanceur + conteneurs
	"$(S2)/reseau.sh" etat

s2-leader: outils ## Qui est le leader (Raft ou SmartBFT, détecté automatiquement)
	cd "$(S2)" && bash leader.sh

s2-acte: outils ## Enregistre un acte (ID=… pour choisir l'identifiant) ; attendu : status (VALID)
	cd "$(S2)" && ./acte.sh enregistrer "$(ID)"
	@echo "Pour le relire : make s2-lire ID=$(ID)"

s2-lire: outils ## Lit un acte (ID obligatoire) : make s2-lire ID=ACTE-2026-0001
	@$(if $(filter command line,$(origin ID)),,$(error Donne l'identifiant d'un acte déjà enregistré : make s2-lire ID=ACTE-2026-0001))
	cd "$(S2)" && bash lire.sh "$(ID)"

##@ Lab S2, partie 2 — chasser, durcir, superviser
s2-piege: outils ## Prépare le réseau piégé (il faut avant : make s2-raft s2-chaincode)
	cd "$(S2)" && ./preparer-partie2.sh

s2-politique-and: outils ## Corrige la faille 1 : redéploie le chaincode en AND (VERSION=1.2 par défaut)
	VERSION=$(VERSION) "$(S2)/reseau.sh" chaincode

s2-durcir: outils ## Corrige les failles 2, 4, 8 : applique durci.yaml et vérifie que le réseau marche
	cd "$(S2)" && bash durcissement/durcir-et-verifier.sh

s2-passerelle: outils ## Corrige les failles 5, 6 : nouvelle identité, passerelle en HTTPS + jeton sur 127.0.0.1
	cd "$(S2)" && bash passerelle/securiser.sh

s2-preuves: outils ## Vérifie chaque correction, une ligne OK / ÉCHEC par faille
	cd "$(S2)" && bash verifier-durcissement.sh

s2-supervision: outils ## Démarre Prometheus, blackbox et Grafana en TLS mutuel (il faut avant : make s2-durcir)
	cd "$(S2)" && bash surveillance/demarrer.sh

s2-alertes: outils ## Déclenche les 2 alertes (arrêt d'orderer2 + 6 refus) et vérifie qu'elles passent FIRING
	cd "$(S2)" && bash captures.sh --sans-photo

s2-captures: outils ## Déclenche les alertes puis photographie Prometheus et Grafana dans lab-s2/captures/
	cd "$(S2)" && bash captures.sh

s2-defi: outils ## Le défi : révoque l'identité agent-compromis dans le canal, avec chaque étape expliquée
	cd "$(S2)" && bash defi-revocation.sh

s2-arreter: outils ## Arrête TOUT (passerelle, supervision, réseau) — fin de séance
	-cd "$(S2)" && test -f passerelle/passerelle.pid && kill "$$(cat passerelle/passerelle.pid)" 2>/dev/null; true
	-cd "$(S2)/surveillance" && docker compose down -v 2>/dev/null; true
	"$(S2)/reseau.sh" bas
	@echo "OK : tout est arrêté."

##@ Git et ménage
secrets: ## Avant un commit : vérifie qu'aucune clé privée n'est suivie par Git
	@f=$$(git ls-files | grep -v GUIDE-JACOB.md | xargs grep -lIs "PRIVATE KE[Y]" || true); \
	 if [ -n "$$f" ]; then echo "DANGER, clé privée dans : $$f"; exit 1; else echo "OK : aucune clé privée dans les fichiers suivis par Git"; fi

nettoyer: ## Supprime les caches (__pycache__, .pytest_cache)
	find . -name __pycache__ -o -name .pytest_cache -o -name .ipynb_checkpoints | grep -v "/.venv/" | xargs rm -rf
	@echo "OK : caches supprimés"
