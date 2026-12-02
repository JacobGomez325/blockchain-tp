# Présenter mon travail à l'oral — version simple

À lire à voix haute, deux ou trois fois. Chaque partie dit **quoi dire**, avec **les mots justes** et **un chiffre** que tu as mesuré. Si tu oublies un chiffre, dis « de l'ordre de » : mieux vaut être approximatif que se tromper.

## 0. Le fil rouge : une seule idée à retenir

> « Dans un registre **ouvert**, la sûreté est une **probabilité**. Dans un registre **d'organisations** comme Fabric, elle est **garantie**, tant qu'on respecte les hypothèses. Mes trois labs mesurent ça de trois façons : par la simulation, sur un vrai réseau, et dans le code. »

Si tu perds le fil, reviens à cette phrase.

## 1. Si on te demande « qu'est-ce que vous avez fait ? » (1 minute)

> « J'ai fait les trois labs, jusqu'au palier défi.
>
> Dans le **lab S1**, j'ai écrit un simulateur pour mesurer des attaques sur le consensus : les forks, la réécriture d'historique, et les attaques sur PBFT.
>
> Dans le **lab S2**, j'ai déployé un vrai réseau Hyperledger Fabric. J'ai provoqué des pannes pour voir ce que Raft et SmartBFT tolèrent. Ensuite j'ai audité un réseau mal configuré : j'ai trouvé huit failles, je les ai prouvées, corrigées, et j'ai mis en place la supervision.
>
> Dans le **lab S3**, j'ai audité un chaincode : j'ai trouvé sept défauts, chacun prouvé par un test qui échoue avant la correction et réussit après.
>
> Tout est automatisé avec des commandes `make`, donc on peut refaire les tests en une commande. »

## 2. Lab S1 — les simulations (30 secondes)

**Les mots à utiliser** : fork, finalité probabiliste, quorum, byzantin, Sybil.

> « Dans un registre ouvert, quand deux blocs sont trouvés en même temps, il y a un **fork**. Plus les blocs sont rapides par rapport au temps de propagation, plus il y en a. Pour réécrire l'historique, un attaquant doit rattraper les confirmations : c'est ce qu'on appelle la **finalité probabiliste**, car le risque baisse avec le nombre de confirmations mais ne devient jamais nul.
>
> Avec PBFT, c'est différent : il n'y a **aucun fork tant que le nombre de nœuds malhonnêtes reste inférieur ou égal à f**, et dès qu'on dépasse f, la sûreté tombe. »

**Un chiffre à retenir** : avec 4 nœuds et 2 malhonnêtes, on a **des forks** (2 cas sur 4) ; avec 1 seul malhonnête, **aucun**.

**Le piège** : la formule de Nakamoto **sous-estime** le risque (5 % annoncé, environ 7 % réel pour q = 25 % et 6 confirmations).

## 3. Lab S2, partie 1 — les pannes (30 secondes)

**Les mots à utiliser** : leader, élection, quorum, changement de vue, résultat inconnu.

> « J'ai arrêté des ordonnanceurs pour voir ce que le réseau tolère. Avec **Raft à 3 nœuds**, un nœud en panne ne gêne pas : un nouveau leader est élu en environ **8 secondes**. À deux nœuds en panne, il n'y a plus de majorité, donc plus aucun bloc : le réseau choisit de **s'arrêter plutôt que de risquer deux historiques**.
>
> Avec **SmartBFT à 4 nœuds**, c'est pareil : il tolère un nœud, pas deux, et il met environ une minute à revenir, par un **changement de vue**. »

**La leçon à dire absolument** :
> « Un **timeout n'est pas un échec : c'est un résultat inconnu**. J'ai vu un acte qui avait expiré être inscrit plus tard. Un bon client vérifie avant de renvoyer. »

## 4. Lab S2, partie 2 — l'audit et le durcissement (1 minute)

**Les mots à utiliser** : politique d'endossement, surface d'attaque, TLS mutuel, CRL, preuve.

> « Le réseau avait huit failles volontaires. Les trois plus graves :
> 1. La **politique d'endossement était un OU** : une seule organisation suffisait pour écrire. Je l'ai passée en **ET**.
> 2. La **base CouchDB était ouverte** à tout le réseau avec le mot de passe par défaut. Je l'ai fermée et changé les identifiants.
> 3. Une **clé privée d'administrateur était restée dans l'historique Git**. Supprimer le fichier ne suffit pas, il faut **révoquer** la clé.
>
> Pour chaque faille, j'ai fait la même chose : je **constate**, je **prouve** avec une commande, je **corrige**, et je **refais la même commande pour montrer qu'elle échoue maintenant**. »

**Un chiffre à retenir** : mon script de vérification donne **9 échecs avant** les corrections et **11 réussites après**.

**Le défi** :
> « J'ai révoqué une identité compromise **dans le canal**. Révoquer dans l'autorité de certification ne suffit pas, car les pairs vérifient les identités avec la configuration du canal. Il a fallu **une seule signature** d'un administrateur de l'Org1. »

## 5. Lab S3 — l'audit du chaincode (45 secondes)

**Les mots à utiliser** : déterminisme, endosseur, état public, lecture fantôme, preuve par test.

> « Le chaincode du prestataire passait ses propres tests, mais il avait **sept défauts**. Par exemple :
> - il lisait l'**horloge locale** : deux pairs écrivent deux dates différentes et la transaction échoue ;
> - il parcourait une **map**, dont l'ordre est aléatoire en Go ;
> - **n'importe qui pouvait annuler un acte de naissance** ;
> - les **noms des enfants étaient en clair** dans l'état public, copiés chez tous les membres.
>
> Pour chacun, j'ai écrit un test qui **échoue sur le code d'origine** et **réussit après la correction**. Les outils automatiques, eux, n'ont presque rien trouvé : `gosec` zéro, et les règles fournies un défaut sur sept. Il faut donc la **revue manuelle**. »

**La partie journal transparent** (en une phrase) :
> « J'ai aussi écrit un vérificateur de preuves de Merkle : on peut prouver qu'une entrée est dans le journal, ou que le journal n'a pas été modifié, sans avoir toutes les entrées. »

## 6. Le « comment je m'y prends » (20 secondes)

> « Pour que tout soit reproductible, j'ai mis des commandes `make`. `make tests` relance tous les tests, et pour S2, `make s2-preuves` montre l'état de chaque faille. Les secrets ne sont jamais dans le dépôt. »

## 7. Si on te pose une question piège

| Question | Réponse courte |
|---|---|
| Pourquoi Fabric n'a pas de fork ? | « Un seul leader propose, un quorum valide : il n'y a pas de production concurrente. » |
| Pourquoi pas simplement supprimer la clé dans Git ? | « Toutes les copies existantes la contiennent : la clé est compromise, il faut la révoquer. » |
| Pourquoi les outils automatiques ont échoué ? | « Ils connaissent Go, pas Fabric : ils ne savent pas qu'une map ou une variable globale est grave dans un chaincode. » |
| Pourquoi un test qui passe avant la correction ne prouve rien ? | « Parce qu'il ne teste pas le défaut. La preuve, c'est rouge avant, vert après. » |
| Pourquoi 4 nœuds pour 1 byzantin ? | « Il faut 3f + 1 pour que deux quorums aient toujours un honnête en commun. » |
| Vous avez fait seul ? | « Oui, j'ai tenu les rôles équipe rouge et équipe bleue l'un après l'autre. C'est écrit dans mon rapport. » |

**Si tu ne sais pas** : dis « je ne me souviens pas du chiffre exact, mais je peux le retrouver avec cette commande » (`make s2-preuves`, `make s3-preuves-rouges`…). C'est une bonne réponse : tu montres que tu sais où chercher.

## 8. Si on te demande comment tu as travaillé

Réponds honnêtement. Ce qui compte pour l'enseignant, c'est que tu **comprennes** et que tu saches **refaire**. Pour y arriver :
1. relance les commandes toi-même (`make tests`, puis le parcours S2) ;
2. lis les explications des défauts (guide, section 6.3) et des failles (section 7.3) ;
3. entraîne-toi sur les questions de la section 11 du guide, à voix haute.

## 9. Conseils pour l'oral

- **Commence par le fil rouge** (section 0), puis un lab à la fois.
- **Un chiffre par idée**, pas dix.
- **Pas de jargon sans le définir** : « un quorum, c'est le nombre minimal de votes pour décider ».
- **Montre une commande** si on te laisse un ordinateur : `make tests` (1 minute) est la plus parlante.
- Respire, parle lentement. Il vaut mieux dire trois choses justes que dix choses à moitié.
