# Lab S1 — Page d'analyse : attaques de consensus en simulation

**Étudiant :** GOMEZ Jacob (seul) · **Palier :** défi · Tests : `pytest -q` → 18 passed (socle 14, approfondissement 3, défi 1)

Toutes les mesures ci-dessous viennent de `lab-s1.ipynb` (graines fixées, reproductibles) et retrouvent les valeurs de contrôle du guide.

## 1. Forks et finalité (questions 1, 2)

| d \ T | 15 s | 60 s | 600 s |
|---|---|---|---|
| 10 s — approximation / simulation | 0,487 / 0,462 | **0,154 / 0,147** | 0,017 / 0,017 |
| 30 s — approximation / simulation | 0,865 / 0,820 | 0,393 / 0,375 | 0,049 / 0,046 |

**Registre ouvert.** La proportion de forks dépend du rapport d/T (P ≈ 1 − e^(−d/T)) : à d = 10 s, raccourcir T de 600 s à 60 s multiplie les forks par 9. L'écart simulation/formule (0,82 contre 0,865) s'explique par le facteur 1 − 1/20 : un producteur ne crée pas de fork avec lui-même.
**Registre d'organisations.** En Raft ou SmartBFT, un seul leader propose et un quorum valide : pas de production concurrente, donc aucun fork, quelle que soit la latence ; la latence ralentit l'accord sans créer de branche.

## 2. Réécriture d'historique (questions 3, 4, 5)

| q = 0,25 | z = 1 | z = 3 | z = 6 | z = 10 |
|---|---|---|---|---|
| Nakamoto | 0,5223 | 0,1961 | **0,0499** | 0,0085 |
| Simulation | 0,4981 | 0,2024 | 0,0693 | 0,0177 |
| Rosenfeld (exacte) | 0,5000 | 0,2070 | **0,0687** | 0,0178 |
| Ruine du joueur | — | — | 0,0014 | — |

« Attendre z confirmations », c'est exiger que l'attaquant comble un retard de z blocs. La probabilité de réussite décroît exponentiellement avec z si q < 1/2, sans jamais s'annuler : **finalité probabiliste**. La simulation suit la valeur exacte ; la formule de Nakamoto sous-estime le risque d'un facteur 1,4 à z = 6 et 2 à z = 10 ; la ruine du joueur l'ignore (×50) car elle oublie le minage pendant les confirmations.
**Registre d'organisations.** Un bloc Raft/SmartBFT n'est livré qu'après accord du quorum, et il n'existe qu'une chaîne : **finalité immédiate**, 0 confirmation. Le prix est la disponibilité (arrêt sans quorum, Lab S2).

## 3. Grappe PBFT (question 6)

| (n, byzantins) | (4,1) | (4,2) | (6,1) | (6,2) | (7,2) | (7,3) | (10,3) | (10,4) |
|---|---|---|---|---|---|---|---|---|
| essais / forks | 8 / 0 | 4 / **2** | 32 / 0 | 16 / **6** | 32 / 0 | 16 / **6** | 128 / 0 | 64 / **20** |

Aucun fork tant que byzantins ≤ f = ⌊(n−1)/3⌋ ; des forks dès qu'on dépasse f. 6 nœuds ne tolèrent qu'un byzantin, comme 4 : il en faut 7 pour en tolérer 2.
**Le fork de n = 4 avec 2 byzantins.** Quorum 3 ; deux quorums ont au moins 3 + 3 − 4 = 2 membres communs. Avec la répartition {3: A, 4: B}, A obtient {1, 2, 3} et B {1, 2, 4} : l'intersection {1, 2} ne contient que les byzantins, qui votent deux fois. Avec un seul byzantin, l'intersection garde au moins un honnête, qui refuse le second bloc.
**Registre ouvert.** Pas de seuil dur : la sûreté s'y dégrade continûment avec q (section 2), alors qu'en BFT elle est totale jusqu'à f puis tombe d'un coup.

## 4. Approfondissement — rétention de blocs (question 7)

| α | 0,25 | 0,30 | 0,35 | 0,40 |
|---|---|---|---|---|
| γ = 0 : théorie / simulation | 0,195 / 0,196 | 0,273 / 0,275 | 0,367 / 0,368 | 0,484 / 0,490 |
| γ = 0,5 : théorie / simulation | 0,250 / 0,251 | 0,327 / 0,329 | 0,416 / 0,418 | 0,526 / 0,531 |

Au-delà du seuil (1 − γ)/(3 − 2γ) — 1/3 pour γ = 0, 1/4 pour γ = 0,5 — retenir ses blocs donne une part du registre supérieure à α : une influence sur ce qui y entre et dans quel ordre, même sans valeur monétaire.
**Registre d'organisations.** Sans course ni règle de la plus longue chaîne, et avec une finalité immédiate, retenir un bloc ne fait que retarder le consensus ; le leader fautif est remplacé (élection Raft, changement de vue BFT). L'attaque n'a pas de sens.

## 5. Défi — Sybil et éclipse (question 8)

| k Sybil (50 honnêtes) | 50 | 100 | 200 | 400 | 400, 2 ancres |
|---|---|---|---|---|---|
| s = 4 / 8 / 12 connexions | 0,062 / 0 / 0 | 0,203 / 0,035 / 0,005 | 0,398 / **0,155** / 0,068 | 0,603 / 0,367 / 0,225 | 0 (s = 8) |

Théorie pour k = 200, s = 8 : 0,168 (mesuré 0,155). Plus de connexions retarde l'attaque, mais des identités gratuites la relancent ; deux ancres la rendent impossible.
**Registre d'organisations.** Dans Fabric, une identité est un certificat délivré par l'AC d'une organisation membre et vérifié par le **MSP du canal** : l'attaquant ne peut pas en fabriquer, et les pairs d'ancrage et les consentants sont fixés dans la configuration du canal (des « ancres » imposées). L'attaque Sybil est neutralisée à la racine.
