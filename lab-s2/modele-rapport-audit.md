# Lab S2, partie 2 — Rapport d'audit du réseau etatcivil

**Auteur :** GOMEZ Jacob (seul : rôles équipe rouge et équipe bleue tenus successivement) · **Date :** 1ᵉʳ décembre 2026

Réseau piégé préparé par `preparer-partie2.sh` à 11:01:54 (Option A, macOS). Heures locales WAT (UTC+1) ; journaux Docker en UTC.
Palier atteint : **défi** — 8 failles constatées, prouvées et corrigées ; supervision en TLS mutuel ; révocation d'identité dans le canal.

## Synthèse

| # | Faille (une phrase) | Famille | STRIDE | Probabilité | Impact | Corrigée ? |
|---|---|---|---|---|---|---|
| 1 | La politique d'endossement du chaincode (v1.1, séquence 2) est `OR('Org1MSP.peer','Org2MSP.peer')` : une seule organisation suffit à écrire. | Politique d'endossement | Tampering, Elevation of privilege | Haute | Critique | Oui (v1.2, AND) |
| 2 | Les bases CouchDB des deux pairs sont publiées sur toutes les interfaces (5984, 7984) avec le compte administrateur par défaut `admin/adminpw`. | Exposition des services | Information disclosure, Tampering | Haute | Critique | Oui |
| 3 | La clé privée de l'administrateur de l'Org1 a été commitée dans `config-reseau` ; le commit « Retrait des secrets » la laisse dans l'historique Git ; les identifiants CouchDB y figurent aussi (`connexion.yaml`). | Secrets | Spoofing, Elevation of privilege | Haute | Critique | Oui (révocation + remplacement) |
| 4 | Les ports d'administration des ordonnanceurs (osnadmin 7053/7055/7057), les services d'opérations (9443-9447) et les AC (7054, 8054, 9054, 17054…) sont publiés sur 0.0.0.0. | Exposition des services | Information disclosure, Denial of service | Moyenne | Élevé | Oui |
| 5 | Le certificat de l'identité `passerelle@org1` ne vaut que 48 h (expire le 3 décembre 2026 à 10:02:57 UTC), sans alerte possible. | Certificats | Denial of service | Certaine | Moyen | Oui (nouvelle identité 1 an) |
| 6 | La passerelle de consultation écoute en HTTP clair sur toutes les interfaces (`*:8080`), sans authentification, et enregistre des actes. | Chiffrement des communications | Spoofing, Information disclosure, Tampering | Haute | Élevé | Oui |
| 7 | Deux exploitants (Amina, Kossi) utilisent la même identité `org1admin`, qui est aussi `Admin@org1` (et la clé fuitée de la faille 3). | Identités | Repudiation, Spoofing | Certaine | Élevé | Oui (identités individuelles, org1admin révoqué) |
| 8 | Les services d'opérations répondent en HTTP clair, sans authentification : métriques lisibles et `PUT /logspec` permet de rendre les journaux muets. | Service d'opérations | Information disclosure, Tampering (de la journalisation), Repudiation | Moyenne | Élevé | Oui (TLS mutuel) |

---

## Fiche par faille

### Faille n° 1 — Politique d'endossement OR
- **Constat** : la définition engagée du chaincode `etatcivil` (Version 1.1, Sequence 2) a pour politique de validation une règle « 1 parmi 2 » : un OR entre les pairs des deux organisations.
- **Preuve** (11:03:16 puis 11:04:55) :
```
$ peer lifecycle chaincode querycommitted -C etatcivil -n etatcivil
Version: 1.1, Sequence: 2, Endorsement Plugin: escc, Validation Plugin: vscc, Approvals: [Org1MSP: true, Org2MSP: true]
$ … --output json | jq -r .validation_parameter | base64 -d > politique.pb
$ configtxlator proto_decode --input politique.pb --type protos.ApplicationPolicy | jq -c .signature_policy.rule
{"n_out_of":{"n":1,"rules":[{"signed_by":0},{"signed_by":1}]}}
$ peer chaincode invoke … "${PAIR1[@]}" -c '{"function":"EnregistrerNaissance","Args":["ACTE-2026-0901",…]}' --waitForEvent
committed with status (VALID)          # endossée par l'Org1 SEULE
```
- **Risque** : l'endossement multi-organisations est la garantie centrale du consortium : avec un OR, une organisation (ou un attaquant qui contrôle un seul pair, par exemple avec la clé fuitée de la faille 3) inscrit des actes que l'autre n'a jamais vérifiés, et pourrait exécuter une version modifiée du chaincode sur son pair. STRIDE : Tampering, Elevation of privilege. Probabilité haute (aucune compétence particulière), impact critique (intégrité de l'état civil).
- **Détection** : invisible dans les journaux (la transaction est valide). Visible seulement en décodant la définition engagée, ou dans le registre (bloc décodé : un seul endossement). Les métriques ne la distinguent pas d'une transaction normale. **Constat d'audit : aucune alerte ne couvre un changement de politique** ; il faudrait surveiller les transactions `_lifecycle`.
- **Correction** (11:11:15) : `VERSION=1.2 ./reseau.sh chaincode` (politique par défaut `AND('Org1MSP.peer','Org2MSP.peer')`, séquence 3, approuvée par les deux organisations). Preuve :
```
Version: 1.2, Sequence: 3, … Approvals: [Org1MSP: true, Org2MSP: true]
{"n_out_of":{"n":2,"rules":[{"signed_by":0},{"signed_by":1}]}}
11:12:21  même invoke, endossé par l'Org1 seule  → committed with status (ENDORSEMENT_POLICY_FAILURE)
          ./acte.sh enregistrer ACTE-2026-0105 (deux endosseurs)  → status (VALID)
```
  L'acte ACTE-2026-0901, inscrit pendant la période OR, reste dans le registre : il doit être examiné par l'Org2 (et annulé si besoin par un officier).

### Faille n° 2 — CouchDB exposée avec les identifiants par défaut
- **Constat** : `couchdb0` (0.0.0.0:5984) et `couchdb1` (0.0.0.0:7984) sont joignables depuis toutes les interfaces de la machine, avec `admin/adminpw`, compte administrateur du serveur CouchDB.
- **Preuve** (11:03:06, 11:04:08, 11:04:15) :
```
$ docker ps --format 'table {{.Names}}\t{{.Ports}}'
couchdb1   0.0.0.0:7984->5984/tcp
couchdb0   0.0.0.0:5984->5984/tcp
$ curl -s http://admin:adminpw@localhost:5984/_all_dbs
["_replicator","_users","etatcivil_","etatcivil__lifecycle",…,"etatcivil_etatcivil","etatcivil_lscc","fabric__internal"]
$ curl -s "http://admin:adminpw@localhost:5984/etatcivil_etatcivil/_all_docs?include_docs=true"
{"id":"ACTE-2026-0101","commune":"Cotonou","statut":"valide",…}
$ curl -s http://admin:adminpw@localhost:5984/_session | jq -c .userCtx
{"name":"admin","roles":["_admin"]}
```
- **Risque** : n'importe qui sur le réseau de la salle lit l'état mondial complet de l'Org1 (et de l'Org2 sur 7984), sans passer par le chaincode ni le contrôle d'accès. Avec le rôle `_admin`, il peut aussi **modifier l'état** : le pair servirait alors des lectures falsifiées (requêtes `LireActe`) et endosserait sur un état faux, sans que le registre de blocs soit touché ; ou supprimer les bases (déni de service). Démonstration limitée à la lecture (règles d'engagement). STRIDE : Information disclosure, Tampering, DoS. Probabilité haute, impact critique.
- **Détection** : **invisible** pour l'équipe bleue : CouchDB n'est ni dans Prometheus ni dans les journaux des pairs ; seul `docker logs couchdb0` montre les requêtes HTTP (`GET /etatcivil_etatcivil/_all_docs 200`). Constat d'audit : la base d'état n'est pas supervisée.
- **Correction** (11:06:01, `durcissement/durci.yaml`) : `ports: !reset []` sur couchdb0 et couchdb1 (la base n'est plus joignable que par son pair, dans le réseau Docker) ; identifiants remplacés par `${COUCHDB_UTILISATEUR}` / `${COUCHDB_MDP}` lus dans `durcissement/.env` (droits 600, ignoré par Git), appliqués aussi aux variables `CORE_LEDGER_STATE_COUCHDBCONFIG_USERNAME/_PASSWORD` des pairs. Preuve :
```
couchdb0   4369/tcp, 5984/tcp, 9100/tcp          # plus aucun port publié
$ curl -s http://admin:adminpw@localhost:5984/ ; echo "→ code $?"
→ code 7                                          # connexion refusée
11:07:52  ./acte.sh enregistrer ACTE-2026-0104 → status (VALID) ; ./acte.sh lire ACTE-2026-0101 → {"statut":"valide"}
```
  Incident pendant la correction (consigné) : peer0.org1 a démarré avant que CouchDB ait créé le nouveau compte et s'est arrêté (`panic: … CouchDB … Status Code:401 … Name or password is incorrect`) ; `docker start peer0.org1.example.com` a suffi. En production : `depends_on` avec contrôle de santé sur CouchDB.

### Faille n° 3 — Clé privée d'administrateur dans l'historique Git
- **Constat** : le dépôt `config-reseau` contient, au commit `6a99c63` (« Ajout des accès admin pour les scripts de déploiement »), `secrets/admin-org1/cle-privee.pem` et `certificat.pem`. Le commit `97ce7b3` (« Retrait des secrets du dépôt ») supprime les fichiers et ajoute un `.gitignore`, mais l'historique les conserve. `connexion.yaml` (commit initial) contient en clair `http://admin:adminpw@localhost:5984`.
- **Preuve** (11:04:15) :
```
$ git log --stat
97ce7b3 … Retrait des secrets du dépôt      secrets/admin-org1/cle-privee.pem | 5 -----
6a99c63 … Ajout des accès admin…            secrets/admin-org1/cle-privee.pem | 5 +++++
$ git show 6a99c63:secrets/admin-org1/certificat.pem | openssl x509 -noout -subject -issuer -enddate
subject=… OU=admin, CN=org1admin   issuer=… CN=ca.org1.example.com   notAfter=Dec  1 10:01:00 2027 GMT
empreinte de la clé publique : clé fuitée = certificat fuité = Admin@org1 en service
caafca3f570c75…  (identiques)
```
- **Risque** : quiconque a eu une copie du dépôt (clone, sauvegarde, poste d'un ancien membre) détient la clé de l'**administrateur de l'Org1** : il peut signer des transactions au nom de l'Org1, des mises à jour de configuration du canal (politique `Admins` de l'Org1 = 1 signature), installer et approuver des chaincodes. STRIDE : Spoofing, Elevation of privilege. Probabilité haute, impact critique.
- **Détection** : impossible par l'infrastructure : une transaction signée avec la clé volée est indiscernable d'une transaction légitime (même identité). Seul l'audit du dépôt la révèle. Constat : il faut un scanner de secrets en CI (gitleaks, trufflehog) et un `.gitignore` posé **avant** le premier commit.
- **Correction** : nettoyer l'historique ne suffit pas (toutes les copies du dépôt contiennent la clé) : la clé est **compromise, elle se révoque et se remplace**. Appliqué (11:13:24 → 11:14:15, voir le défi) : nouvelles identités d'administration individuelles délivrées par l'AC de l'Org1 (`amina`, `kossi`, `admin-exploitation`, type admin, `--id.maxenrollments 1`) ; `fabric-ca-client revoke -e org1admin -r keycompromise --gencrl` ; CRL ajoutée au MSP Org1 de la configuration du canal par une mise à jour signée par `admin-exploitation`. Preuve :
```
Admin@org1 (clé fuitée)  → Error: … access denied: channel [etatcivil] creator org [Org1MSP]
journal du pair : could not validate identity against certification chain: The certificate has been revoked
admin-exploitation       → committed with status (VALID)
```
  Puis remplacement du dossier `users/Admin@org1.example.com/msp` (utilisé par les scripts) par la nouvelle identité ; `./acte.sh enregistrer ACTE-2026-0106` → VALID. Le mot de passe CouchDB de `connexion.yaml` est rendu caduc par la faille 2 (nouveaux identifiants). Reste à faire hors lab : purger l'historique (`git filter-repo`) pour limiter les copies futures, et vérifier les transactions signées par `org1admin` depuis le 15 septembre.

### Faille n° 4 — Ports d'administration, d'opérations et des AC exposés
- **Constat** : `0.0.0.0:7053`, `7055`, `7057` (osnadmin), `0.0.0.0:9443-9447` (opérations), `0.0.0.0:7054/17054`, `8054/18054`, `9054/19054` (AC et leurs opérations).
- **Preuve** (11:03:06) :
```
orderer.example.com  0.0.0.0:7050->7050/tcp, 0.0.0.0:7053->7053/tcp, 0.0.0.0:9443->9443/tcp
ca_org1              0.0.0.0:7054->7054/tcp, 0.0.0.0:17054->17054/tcp
$ curl -s http://localhost:9443/healthz  → {"status":"OK",…}
```
- **Risque** : ces services ne concernent que l'exploitant. osnadmin exige un certificat TLS client (le risque est limité tant que les clés ne fuient pas — mais la faille 3 montre qu'elles fuient) ; les AC exposées permettent des tentatives d'inscription par force brute sur les secrets d'enrôlement ; les opérations, voir faille 8. Surface d'attaque inutile. STRIDE : Information disclosure, DoS. Probabilité moyenne, impact élevé.
- **Détection** : visible par l'équipe bleue avec `docker ps` / `ss -ltnp`, pas dans les journaux.
- **Correction** (11:06:01) : `ports: !override` dans `durci.yaml` — ports de service (7050, 7052, 7056, 7058, 7051, 9051) inchangés pour les partenaires ; administration, opérations et AC publiés sur `127.0.0.1` seulement. Preuve :
```
orderer.example.com  127.0.0.1:7053->7053/tcp, 0.0.0.0:7050->7050/tcp, 127.0.0.1:9443->9443/tcp
ca_org1              127.0.0.1:7054->7054/tcp, 127.0.0.1:17054->17054/tcp
peer0.org1           0.0.0.0:7051->7051/tcp, 127.0.0.1:9444->9444/tcp
```

### Faille n° 5 — Certificat de 48 h pour la passerelle
- **Constat** : `users/passerelle@org1.example.com` : `notBefore=Dec 1 10:02:57 2026 GMT`, `notAfter=Dec 3 10:02:57 2026 GMT` ; tous les autres certificats valent un an (`Dec 1 10:01:00 2027`). Il est utilisé par la passerelle de consultation (`/sante` → `"identite": "passerelle@org1.example.com"`).
- **Preuve** (11:04:35) :
```
$ for c in $(find . -name "*.pem" -path "*signcerts*") …   (trié par date)
Dec 3 10:02:57 2026 ./peerOrganizations/org1.example.com/users/passerelle@org1.example.com/msp/signcerts/cert.pem
Dec 1 10:01:00 2027 ./ordererOrganizations/example.com/msp/signcerts/cert.pem …
$ openssl x509 -in <passerelle> -noout -checkend $((7*86400)) || echo "EXPIRE SOUS 7 JOURS"
EXPIRE SOUS 7 JOURS
```
- **Risque** : dans 48 h, toutes les lectures et écritures de la passerelle échouent : interruption du service de consultation des actes (un week-end suffit). STRIDE : DoS. Probabilité certaine, impact moyen.
- **Détection** : **non détectable par la supervision fournie** : la sonde `sonde_tls` ne mesure que les certificats TLS présentés par les ports des nœuds ; les certificats de signature des identités clientes ne sont présentés nulle part. Constat d'audit : il faut un inventaire des identités avec date d'expiration (script `openssl -checkend` en tâche planifiée, ou métrique exportée).
- **Correction** (11:12:48) : nouvelle identité `passerelle-v2` inscrite par l'AC de l'Org1, durée normale (`notAfter=Dec 1 10:13:00 2027 GMT`), utilisée par la passerelle relancée (`--identite`). Le secret d'inscription, apparu dans la sortie de `register`, a été changé aussitôt (`fabric-ca-client identity modify passerelle-v2 --secret …`).

### Faille n° 6 — Passerelle en HTTP clair, sur toutes les interfaces, sans authentification
- **Constat** : `python3 passerelle.py` lancé sans option : écoute `*:8080`, HTTP, `jeton = None` (« l'équipe précédente n'avait prévu aucune authentification ») ; `POST /acte` enregistre des actes au nom de l'Org1.
- **Preuve** (11:03:06, 11:04:08) :
```
$ lsof -iTCP -sTCP:LISTEN -nP | grep 8080
Python  94596  tcm  3u  IPv4  TCP *:8080 (LISTEN)
$ curl -s http://localhost:8080/acte/ACTE-2026-0101
{"docType": "acte", "id": "ACTE-2026-0101", "commune": "Cotonou", …}
```
- **Risque** : toute machine de la salle lit et **écrit** des actes via la passerelle, avec l'identité Org1 de la passerelle ; trafic interceptable (pas de TLS). STRIDE : Spoofing, Information disclosure, Tampering. Probabilité haute, impact élevé.
- **Détection** : `passerelle/passerelle.log` trace chaque requête avec son adresse d'origine (`2026-12-01T11:04:08 127.0.0.1 "GET /acte/ACTE-2026-0101 HTTP/1.1" 200`) ; mais aucune authentification, donc aucune imputation à une personne.
- **Correction** (11:13:00) : relance avec `--hote 127.0.0.1 --tls tls/cert.pem tls/cle.pem --jeton jeton.txt --identite …/passerelle-v2@org1.example.com/msp` (clé TLS et jeton en 600, ignorés par Git). Preuve :
```
Python 97148  TCP 127.0.0.1:8080 (LISTEN)
$ curl -s http://localhost:8080/sante            → code curl 56 (HTTP clair refusé)
$ curl -sk https://localhost:8080/acte/ACTE-2026-0101            → {"erreur": "authentification requise"}
$ curl -sk -H "Authorization: Bearer <jeton>" https://127.0.0.1:8080/acte/ACTE-2026-0101   → l'acte
```
  Limite : le certificat TLS est auto-signé (à délivrer par une AC d'entreprise en production) et le jeton est unique et partagé (à remplacer par une authentification par utilisateur).

### Faille n° 7 — Identité d'administration partagée
- **Constat** : `config-reseau/equipe/amina` et `equipe/kossi` (dossier ignoré par Git mais présent sur le poste) contiennent le **même** certificat `CN=org1admin, OU=admin` et la **même** clé privée, qui sont aussi ceux d'`Admin@org1`.
- **Preuve** (11:04:20) :
```
equipe/amina/msp/signcerts/cert.pem      = caafca3f570c75  org1admin
equipe/kossi/msp/signcerts/cert.pem      = caafca3f570c75  org1admin
users/Admin@org1.example.com/…/cert.pem  = caafca3f570c75  org1admin
clé equipe/amina/…_sk = clé equipe/kossi/…_sk = caafca3f570c75
```
- **Risque** : traçabilité perdue (le registre dira toujours « org1admin », jamais qui) : impossible d'imputer une action, ni de retirer l'accès d'un seul exploitant (départ, compromission) sans couper les autres. STRIDE : Repudiation, Spoofing. Probabilité certaine, impact élevé.
- **Détection** : impossible dans les journaux ou le registre par construction : c'est précisément le problème.
- **Correction** (11:13:24) : une identité par personne, inscrite auprès de l'AC de l'Org1 (`amina`, `kossi`, type admin, un seul enrôlement chacune) + une identité technique `admin-exploitation` pour les scripts ; l'identité partagée `org1admin` est révoquée et sa CRL publiée dans le canal (voir faille 3 et défi). Les dossiers `config-reseau/equipe/*` sont à détruire.

### Faille n° 8 — Service d'opérations en clair et `/logspec` modifiable
- **Constat** : les services d'opérations des pairs et des ordonnanceurs répondent en HTTP, sans TLS ni authentification ; `PUT /logspec` est accepté.
- **Preuve** (11:04:46-47) :
```
$ docker inspect peer0.org1.example.com … | grep OPERATIONS
CORE_OPERATIONS_LISTENADDRESS=peer0.org1.example.com:9444          # aucune variable CORE_OPERATIONS_TLS_*
$ curl -s http://localhost:9444/metrics | head -1
# HELP chaincode_launch_duration The time to launch a chaincode.
$ curl -s -X PUT -d '{"spec":"fatal"}' http://localhost:9444/logspec -w "HTTP %{http_code}"
HTTP 204
$ curl -s http://localhost:9444/logspec
{"spec":"fatal"}
$ curl -s -X PUT -d '{"spec":"info"}' http://localhost:9444/logspec     → HTTP 204, remis à {"spec":"info"}
```
- **Risque** : un attaquant rend les journaux du pair muets (`fatal`) avant d'agir : l'équipe bleue est aveuglée sans que rien ne casse. Les métriques révèlent l'activité (volumes, organisations, hauteur). STRIDE : Tampering (de la journalisation), Repudiation, Information disclosure. Probabilité moyenne, impact élevé.
- **Détection** : **le changement de niveau n'apparaît pas dans les journaux du pair** (`docker logs peer0.org1.example.com | grep -i logspec` ne renvoie rien) : on ne le voit qu'à l'absence de journaux pendant la période. Constat d'audit majeur : il faut une alerte sur la disparition des journaux (ou sur `logging_entries_checked`), et interdire l'écriture de `/logspec` aux non-exploitants.
- **Correction** (11:06:01, `durci.yaml`) : TLS mutuel sur tous les services d'opérations (`ORDERER_OPERATIONS_TLS_*`, `CORE_OPERATIONS_TLS_*`, `CLIENTAUTHREQUIRED=true`, racine cliente = AC de l'organisation), en plus de la publication sur 127.0.0.1 (faille 4). Preuve :
```
$ curl -s http://localhost:9444/metrics                      → Client sent an HTTP request to an HTTPS server.
$ curl -sk https://localhost:9444/metrics                    → code curl 56 (certificat client exigé)
$ curl -sk -X PUT -d '{"spec":"fatal"}' https://localhost:9444/logspec   → code curl 56
$ curl -s --cacert securite/org1/ca.pem --cert securite/org1/client.crt --key securite/org1/client.key \
    https://peer0.org1.example.com:9444/metrics --resolve peer0.org1.example.com:9444:127.0.0.1
# HELP chaincode_launch_duration …                           → accepté avec le certificat « supervision »
```

---

## Supervision

**Mise en place** (11:08-11:10) : `bash securite/inscrire-supervision.sh` (identité `supervision` dans chaque AC, valable jusqu'au 1ᵉʳ décembre 2027), `prometheus.yml` avec un job HTTPS par organisation (`ordonnanceurs` avec le certificat de l'AC orderer, `pairs_org1`, `pairs_org2` réétiquetés `job=pairs`), puis `docker compose up -d` avec un mot de passe Grafana aléatoire (`surveillance/.grafana-mdp`, ignoré par Git).

État des cibles après durcissement (`/api/v1/targets`) : toutes `up`, en TLS mutuel, sauf `orderer4.example.com:9448` (arrêté en Raft, normal) :
```
ordonnanceurs  orderer.example.com:9443   up      pairs  peer0.org1.example.com:9444  up
ordonnanceurs  orderer2.example.com:9446  up      pairs  peer0.org2.example.com:9445  up
ordonnanceurs  orderer3.example.com:9447  up      sonde_ca  (3 AC)  up    sonde_tls (5 ports)  up
```

**Alertes déclenchées** (`/api/v1/alerts`, 11:10:57) :
```
11:09:46  docker stop orderer2.example.com
11:09:47  6 × AnnulerActe au nom de l'Org1 → message:"accès refusé : Org1MSP n'est pas Org2MSP"
{"alerte":"OrdonnanceurInjoignable","etat":"firing","instance":"orderer2.example.com:9446","depuis":"2026-12-01T10:09:56Z"}
{"alerte":"EchecsDEndossement","etat":"firing","instance":"peer0.org1.example.com:9444","depuis":"2026-12-01T10:09:56Z"}
```
Alertes configurées : `OrdonnanceurInjoignable` (30 s), `EchecsDEndossement` (> 3 refus en 5 min), `CertificatExpireSous30Jours`, `CertificatExpireSous7Jours` (certificats TLS présentés — ne couvrent pas la faille 5).

**Tableau de bord** « Lab S2 — réseau etatcivil » : deux panneaux ajoutés — « Transactions validées par minute » (`sum by (instance)(rate(ledger_transaction_count{channel="etatcivil"}[1m]) * 60)`) et « Propositions refusées par minute ».
Captures du 1ᵉʳ décembre 2026, 11:40-11:41 : orderer2 arrêté à 11:39:20, puis 6 × `AnnulerActe` refusés au nom de l'Org1.

**Prometheus › Alerts** : `OrdonnanceurInjoignable` et `EchecsDEndossement` en FIRING.

![Alertes FIRING dans Prometheus](captures/prometheus-alertes.png)

**Prometheus › Targets** : les cibles des services d'opérations interrogées en HTTPS avec certificat client ; orderer2 est DOWN parce qu'il était arrêté pour déclencher l'alerte (relancé ensuite), orderer4 parce qu'il n'appartient pas au réseau Raft.

![Cibles Prometheus](captures/prometheus-cibles.png)

**Grafana — « Lab S2 — réseau etatcivil »** : orderer2 à 0 dans « Cibles joignables », pic de propositions refusées vers 11:39, et les deux panneaux ajoutés en bas (transactions validées par minute, propositions refusées par minute). Le léger creux sous 0 du panneau des refus est un artefact de `rate()` : les deux compteurs sont échantillonnés à des instants différents.

![Tableau de bord Grafana](captures/grafana-tableau.png)

**Manques de détection relevés** : CouchDB non supervisée (faille 2) ; changement de politique d'endossement sans alerte (faille 1) ; expiration des certificats d'identités clientes non mesurée (faille 5) ; changement de `/logspec` non journalisé (faille 8) ; usage d'une clé volée indiscernable (failles 3, 7).

---

## Défi — révoquer une identité dans le canal

| Heure | Étape | Résultat |
|---|---|---|
| 11:13:24 | 10.1 : `EnregistrerNaissance ACTE-2026-9000` avec `agent-compromis@org1` | `committed with status (VALID)` |
| 11:13:43 | `fabric-ca-client revoke -e agent-compromis -r keycompromise`, puis `revoke -e org1admin -r keycompromise --gencrl` | `Successfully revoked certificates` (séries `42F9CB…2FFF` et `574919…6C63`) ; CRL dans `org1.example.com/msp/crls/crl.pem`, émise par `ca.org1.example.com` |
| 11:14:03 | `peer channel fetch config` (dernier bloc de configuration : 2), ajout de la CRL en base64 à `Org1MSP.values.MSP.value.config.revocation_list`, `compute_update`, enveloppe | `config_update_in_envelope.pb` |
| 11:14:03 | Politique : `mod_policy` = `Admins` ; `Org1MSP.policies.Admins` = `{"n_out_of":{"n":1,"rules":[{"signed_by":0}]}}` sur `{"msp_identifier":"Org1MSP","role":"ADMIN"}` | **1 signature d'un administrateur de l'Org1** |
| 11:14:04 | `peer channel update` signé par **`admin-exploitation`** (nouvel admin, pas l'admin compromis) | `Successfully submitted channel update` |
| 11:14:15 | Transaction avec `agent-compromis` | `Error: error endorsing invoke: … access denied: channel [etatcivil] creator org [Org1MSP]` ; journal du pair : `could not validate identity against certification chain: The certificate has been revoked` |
| 11:14:15 | Transaction avec l'ancien `Admin@org1` (org1admin) | même refus |
| 11:14:15 | `admin-exploitation`, `User1` | `committed with status (VALID)` |

**Question du défi.** Il a fallu **une seule signature** : la valeur modifiée (`MSP` de l'Org1) a pour `mod_policy` la politique `Admins` de l'Org1, qui exige la signature d'un seul administrateur de l'Org1 (règle `1 out of [Org1MSP.ADMIN]`). Aucune signature de l'Org2 n'est nécessaire : chaque organisation gère son propre MSP.
**Si l'administrateur compromis avait été celui de l'Org1 elle-même** — ce qui était le cas ici (faille 3) : l'attaquant, avec cette même règle d'une signature, peut lui aussi modifier le MSP de l'Org1 : retirer la CRL, ajouter sa propre AC racine, ou révoquer les administrateurs légitimes, et c'est le premier qui agit qui gagne. La défense : révoquer d'abord (en signant avec une autre identité d'administration, comme nous l'avons fait), puis faire passer la `mod_policy` du MSP de chaque organisation à une politique plus exigeante (par exemple deux administrateurs de l'organisation, ou la majorité des administrateurs du canal), pour qu'une seule clé volée ne suffise plus. Si l'AC racine elle-même était compromise, il faudrait remplacer le certificat racine du MSP dans le canal, ce qui exige les autres organisations (`/Channel/Application/Admins` = majorité).
Remarques : la CRL produite a un `Next Update` à 24 h, que le MSP de Fabric n'impose pas ; l'acte ACTE-2026-9000, inscrit par l'identité compromise avant la révocation, reste dans le registre et doit être examiné.

## Fichiers rendus
- `durcissement/durci.yaml` (sans `.env`) ; `surveillance/prometheus/prometheus.yml` ; `surveillance/grafana/provisioning/dashboards/lab-s2.json`
- Aucun secret dans le rendu : `.env`, `.grafana-mdp`, `passerelle/tls/`, `passerelle/jeton.txt`, `securite/*/`, `defi/` sont exclus par `.gitignore` ; le dossier piégé `config-reseau/` (clés de l'équipe précédente) n'est pas à rendre.
