# Lab S3 — Tableau des défauts du chaincode EtatCivil 2.0

**Étudiant :** GOMEZ Jacob (seul) · **Palier atteint :** défi (socle 4 + approfondissement 3 + règles semgrep)

Code d'origine conservé dans `chaincode-origine/` ; code corrigé (version 2.1) dans `chaincode/`.
Sorties rouges d'avant correction : `preuves-rouges.txt` ; sorties vertes après : `sortie-tests-verts.txt`.

| # | Fonction | Défaut | Conséquence concrète | Correction | Test (nom) qui échouait avant |
|---|---|---|---|---|---|
| V1 | `EnregistrerNaissance` | **Déterminisme** : `EnregistreLe` lu sur l'horloge locale du pair (`time.Now()`). | Deux endosseurs (Org1 et Org2) écrivent deux dates différentes : les lectures-écritures ne concordent pas, la transaction est rejetée (`ENDORSEMENT_POLICY_FAILURE`) avec la politique AND. Avec une politique OR, la date inscrite dépend du pair qui a endossé, et un pair à l'horloge déréglée peut antidater un acte. | Horodatage de la transaction, signé par le client et identique pour tous : `GetTxTimestamp()`. | `TestV1_DateEnregistrementEstHorodatageTx`, `TestV1_DeuxEndosseursEcriventLaMemeChose` |
| V2 | `PublierStatistiques` | **Déterminisme** : parcours d'une `map` Go, dont l'ordre d'itération est volontairement aléatoire. | Deux endosseurs sérialisent les communes dans un ordre différent : octets différents, la publication échoue la plupart du temps ; quand elle passe, son contenu dépend du hasard. Le test le montre dès le 2ᵉ essai. | Communes triées (`sort.Strings`), plus de parcours de map. | `TestV2_StatistiquesDeterministes` |
| V3 | `AnnulerActe` | **Contrôle d'accès absent** : n'importe quel membre du canal peut annuler n'importe quel acte. | Un agent quelconque de l'Org1 (ou un client compromis) annule l'acte de naissance d'un enfant : l'enfant perd son existence légale dans le registre, sans que l'organisme régional, seul habilité, n'y soit pour rien. | Vérification de l'identité certifiée : MSP `Org2MSP` **et** attribut de certificat `role=officier` (`AssertAttributeValue`). | `TestV3_AnnulerActeReserveAuxOfficiersOrg2` |
| V4 | `EnregistrerNaissance` / `Acte` | **Confidentialité** : noms de l'enfant et de la mère, sexe et numéro de dossier en clair dans l'état public, et dans les arguments de la transaction. | Ces données personnelles sont répliquées chez tous les membres du consortium, dans chaque base CouchDB, et pour toujours dans les blocs : impossible à effacer (droit à l'effacement, loi sur les données personnelles), lisibles par tout administrateur d'un pair. | Noms et sexe passent par le **champ transitoire** `personne` (absent du bloc) et sont écrits dans la **collection privée** `collectionPersonnes` (Org1 seule, `collections_config.json`) ; le dossier n'apparaît que par son empreinte SHA-256. Choix argumenté : la collection privée garde la donnée exploitable par l'état civil et purgeable, alors qu'une empreinte seule la sortirait totalement du système. Limite : l'empreinte d'un numéro de dossier (faible entropie) se retrouve par essais ; elle sert d'index, pas de secret. | `TestV4_PasDeDonneePersonnelleDansEtatPublic` |
| V5 | `EnregistrerNaissance` | **Lecture non revérifiée** : l'anti-doublon repose sur une requête riche CouchDB (`GetQueryResult`), que Fabric ne revérifie pas à la validation (pas de protection contre les lectures fantômes). Bonus : le sélecteur est construit par `Sprintf` avec un argument (injection de sélecteur possible). | Deux transactions concurrentes pour le même dossier de maternité, endossées sur le même état, passent toutes deux le contrôle et sont toutes deux validées : un enfant, deux actes de naissance (fraude à l'identité possible). | Index par **clé composite** `dossier~acte` (empreinte du dossier) : lecture par clé (`GetState`), revérifiée par la validation MVCC ; la seconde transaction est invalidée (`MVCC_READ_CONFLICT`). | `TestV5_PasDeRequeteRicheDansUneEcriture`, `TestV5_DoublonConcurrentDetectable` |
| V6 | `EnregistrerNaissance` | **Relecture de sa propre écriture** : `PutState` du compteur puis `GetState` « pour être sûr » ; en Fabric, `GetState` lit l'état engagé, pas l'écriture en cours. | Le numéro d'ordre renvoyé et inscrit dans l'acte est l'ancien (0 pour le premier acte, puis 1 pour le deuxième…) : numéros décalés, le premier acte de chaque commune porte le numéro 0, et le numéro inscrit diffère du compteur. | Le numéro est calculé (`precedent + 1`) et c'est cette valeur qui est écrite et renvoyée. | `TestV6_NumerotationCroissante` |
| V7 | `PublierStatistiques` (+ `EnregistrerNaissance`) | **État gardé en mémoire** : variable globale `compteursSession`, propre au processus de chaque pair. | Chaque pair compte seulement les actes qu'il a lui-même endossés depuis son dernier démarrage : statistiques différentes d'un pair à l'autre (endossement en échec) et remises à zéro à chaque redémarrage du conteneur. Symptôme dans les tests : la variable survit d'un test à l'autre (`Ouidah 3` au lieu de 2 dans la sortie rouge). | Suppression de la variable : les statistiques se calculent à partir des compteurs `COMPTEUR-<commune>` de l'état engagé, pour la liste de communes passée en argument. | `TestV7_StatistiquesIndependantesDuProcessus` |

## Changement d'interface (à coordonner dans le consortium)

- `EnregistrerNaissance(id, commune, dateNaissance, numeroDossier)` : les noms et le sexe ne sont plus des arguments ; le client les envoie dans le champ transitoire `personne` (`peer chaincode invoke … --transient "{\"personne\":\"<base64 du JSON>\"}"`).
- `PublierStatistiques(communes []string)` : la liste des communes est un argument.
- `Acte` public : `nomEnfant`, `nomMere`, `sexe`, `numeroDossier` remplacés par `empreinteDossier`.
- Déploiement : `--collections-config collections_config.json`.

Les applications clientes (passerelle, scripts `acte.sh`) doivent être modifiées **avant** l'approbation de la version 2.1 par les deux organisations. Les tests du prestataire ont été adaptés par l'aide `personne()` de `contrat_test.go`, sans changer leur contenu.

## Sortie des outils

| Outil | Code d'origine (2.0) | Code corrigé (2.1) |
|---|---|---|
| `go test` (5 tests du prestataire) | PASS | PASS (adaptés à la nouvelle interface) |
| `go test` (9 tests d'audit `TestV…`) | **9 FAIL** (`preuves-rouges.txt`) | 9 PASS |
| `gosec ./...` | Issues : 0 | Issues : 0 |
| `semgrep` règles fournies | 1 résultat : `chaincode-time-now` (V1) | 0 |
| `semgrep` règles du défi (`defi.yaml`) | 5 résultats : V7, V5, V6, V3, V2 | 0 |

**Ce que les outils ont trouvé et manqué.** `gosec` ne trouve rien : il cherche les défauts d'un programme Go ordinaire (injections, cryptographie faible, fichiers) et ignore tout des règles de Fabric (déterminisme, MVCC, réplication de l'état). Les trois règles `semgrep` fournies ne voient que `time.Now()` (V1). Six défauts sur sept, dont tous ceux de l'approfondissement, n'ont été trouvés que par la revue manuelle avec les quatre questions du Module 0. Aucun outil ne peut trouver V4 : savoir qu'un « nom de mère » est une donnée personnelle qui n'a rien à faire dans un état répliqué demande de connaître le métier.

## Défi — règles semgrep (`regles-semgrep/defi.yaml`)

| Règle | Défaut | Faux positifs possibles | Faux négatifs (ce qu'elle rate) |
|---|---|---|---|
| `chaincode-variable-globale` | V7 | Une `var` globale jamais modifiée (une table de constantes) | Un état caché dans un champ du struct `SmartContract`, ou dans un `sync.Map` créé dans `init()` |
| `chaincode-range-map-globale` / `chaincode-range-map-avant-ecriture` | V2 | Un parcours de map dont le résultat est trié ensuite, ou ne sort pas de la fonction (somme) | Une map reçue en paramètre ou retournée par une fonction ; `json.Marshal` d'une map (trié, donc sans danger, mais pas l'ordre d'insertion) |
| `chaincode-requete-riche-avant-ecriture` | V5 | Une requête riche servant seulement à renvoyer un résultat, dans une fonction qui écrit autre chose sans en dépendre | `GetStateByRange` / `GetStateByPartialCompositeKey` mal utilisés ; requête riche dans une fonction appelée (non suivie inter-procéduralement) |
| `chaincode-relecture-propre-ecriture` | V6 | Une relecture volontaire de l'ancienne valeur (rare et suspecte) | Relecture via une autre fonction que `lireEntier`, ou via une clé recalculée dans une autre variable |
| `chaincode-ecriture-sans-controle-acces` | V3 | Une fonction d'écriture ouverte à tous par conception (`PublierStatistiques`, si elle renvoyait `error`) | Un contrôle présent mais faux (MSP comparé à un argument, mauvaise organisation, attribut non vérifié) ; fonctions qui renvoient `(T, error)` |

Commandes : `semgrep --config regles-semgrep/ chaincode-origine --metrics=off` (6 résultats, `sortie-semgrep-origine.txt`) puis `semgrep --config regles-semgrep/ chaincode --metrics=off` (0 résultat, `sortie-semgrep-corrige.txt`).
