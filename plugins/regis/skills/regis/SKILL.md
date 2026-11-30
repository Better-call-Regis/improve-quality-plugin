---
name: regis
description: Corriger un logiciel en suivant la feuille de route priorisée de Regis, le responsable qualité qui audite le code (bugs, défauts de maintenabilité, failles de sécurité, librairies vulnérables). Utiliser à la première session de la journée sur un dépôt pour faire le point sur les priorités, et quand l'utilisateur parle de Regis, de sa feuille de route ou de son audit, ou demande de corriger les problèmes les plus prioritaires, la dette technique, les bugs ou les failles remontés par l'audit.
---

# Regis — corriger selon la feuille de route

Regis audite le code de tous les logiciels de l'organisation et produit une **feuille de route
priorisée** (100 problèmes au plus) : les problèmes à corriger, dans l'ordre d'importance.
Ce skill la lit via le MCP `regis` et corrige les problèmes **dans cet ordre**, un par un.
Pour corriger un lot avec une PR par dépôt, l'utilisateur lance la commande `improve-quality`.

L'agent lit la feuille de route, mais ne la génère pas, n'y ajoute rien et ne marque rien comme
résolu : le client la génère depuis le portail (https://www.bettercallregis.com/) et seul un
nouvel audit fait passer un problème à « Résolu ». **Seule écriture possible** : signaler un
emplacement comme faux positif, preuves à l'appui (section 2 bis), et Regis vérifie chaque signalement.

## 0. Vérifier que le MCP est disponible

Les outils attendus sont `get_roadmap` et `get_roadmap_item` du serveur `regis`, et, selon la
version du serveur, `report_false_positive`. Si ce dernier est absent, ne pas signaler de faux
positif : lister les cas suspects dans le compte rendu pour que l'utilisateur les signale
depuis le portail.
S'ils sont absents, ne pas improviser : donner la commande d'installation de l'outil de
l'utilisateur, puis s'arrêter.

| Outil | Commande |
|---|---|
| Claude Code | `claude mcp add --transport http regis https://mcp.bettercallregis.com/mcp` puis `/mcp` pour se connecter |
| Codex | `codex mcp add regis --url https://mcp.bettercallregis.com/mcp` puis `codex mcp login regis` |
| OpenCode | ajouter `regis` dans `opencode.json` puis `opencode mcp auth regis` |
| Autre | https://github.com/better-call-regis/improve-quality-plugin |

La connexion ouvre le portail Regis, où l'utilisateur autorise l'agent avec son compte.
Ne jamais lui demander de coller un jeton.

## Routine : le point Regis du matin

La feuille de route change à chaque audit : l'agent la consulte **régulièrement**, sans
attendre qu'on la lui demande.

- **Première session de la journée sur un dépôt** : avant la première tâche, faire le point
  Regis (étape 1, en lecture seule) et le présenter en 5 lignes au plus :
  date de la dernière génération, nombre d'éléments pour ce dépôt, les 3 premiers
  (rang, niveau, titre), et ce qui a changé depuis la veille si c'est visible
  (`resolved_locations_count` en hausse, nouveaux éléments en tête, faux positifs
  confirmés ou refusés par Regis depuis le dernier point).
  Puis enchaîner sur la demande de l'utilisateur : le point ne la remplace pas,
  et aucune correction ne démarre sans son accord.
- **Avant de toucher un fichier** qui figure dans les `locations` d'un élément de la feuille de
  route, le signaler : la tâche en cours est peut-être l'occasion de le corriger.
- **Fin de tâche** : si du temps reste ou si l'utilisateur demande « et maintenant ? »,
  proposer le premier élément non traité.
- Rester discret : si le MCP est absent, si le dépôt n'est pas audité
  (`AUDIT_REPOSITORY_NOT_SELECTED`) ou si la feuille de route est vide, le dire en une ligne
  au plus et passer à la suite, sans répéter ce message dans la journée.

## 1. Lire la feuille de route

1. Déterminer le dépôt courant au format `propriétaire/nom` depuis `git remote get-url origin`
   (ex. `git@github.com:acme/shop.git` → `acme/shop`).
2. Appeler `get_roadmap(repository="propriétaire/nom")`. Sans dépôt git, ou si l'utilisateur
   veut une vue d'ensemble, appeler `get_roadmap()` sans argument (tous les logiciels).
3. Lire la réponse :
   - `items` : problèmes « Dans la feuille de route », **déjà triés** par priorité.
     Champs utiles : `id`, `rank`, `score` (sur 100), `priority_level`
     (`critical_urgent` > `urgent` > `normal` > `low` > `very_low`), `kind`
     (`bug`, `code_smell`, `code_vulnerability`, `library_vulnerability`), `title`,
     `repository`, `locations_count`, `resolved_locations_count`, `input_tokens`.
   - `generation.generated_at` : date de la dernière génération. Si elle est nulle ou si
     `items` est vide, le dire à l'utilisateur (feuille de route à générer depuis le portail)
     et s'arrêter.
4. Présenter les premiers éléments (rang, niveau, type, titre) et confirmer avec l'utilisateur
   combien en traiter, sauf s'il l'a déjà dit. Par défaut : le premier.

Ne pas réordonner : l'ordre de Regis fait foi. Ne traiter que les éléments du dépôt courant ;
pour un autre `repository`, le signaler au lieu de changer de dépôt.

## 2. Corriger un élément

Pour chaque élément, dans l'ordre :

1. `get_roadmap_item(id)` → `explanation` (la règle ou la faille), `recommendation`,
   `fix_version` (librairie), et `locations` : `path`, `lines`, `status`, `snippet`
   (extrait du code au commit audité, pour les 10 premiers emplacements).
2. Ignorer les emplacements au statut `resolved` et ceux dont `false_positive_state` vaut
   `declared` (en cours de vérification par Regis) ou `confirmed`. Un emplacement `refused`
   est à corriger : lire `false_positive_response`, l'explication de Regis, avant de s'y attaquer.
   Le code a pu bouger depuis l'audit : retrouver chaque emplacement en comparant `snippet`
   au fichier actuel, pas seulement par numéro de ligne. Un emplacement introuvable ou déjà
   corrigé est noté, pas forcé.
   Si l'examen montre que le problème n'existe pas à un emplacement, voir la section 2 bis
   au lieu de « corriger » du code sain.
3. Corriger selon `kind` :
   - `library_vulnerability` : monter la dépendance à `fix_version` (ou plus récent compatible),
     mettre à jour le fichier de verrouillage, vérifier les changements cassants.
   - `code_vulnerability` : corriger la cause (validation, échappement, contrôle d'accès…),
     pas seulement le symptôme. Ne jamais écrire un secret dans le code ou le commit.
   - `bug` : corriger et ajouter un test qui échouait avant la correction, si le projet a des tests.
   - `code_smell` : refactorer sans changer le comportement.
   Corriger **tous** les emplacements non résolus de l'élément, en suivant `recommendation`
   et les conventions du dépôt (AGENTS.md, CLAUDE.md, linters).
4. Lancer les tests et linters du projet ; ne pas passer à la suite tant qu'ils échouent
   à cause de la correction.
5. Un commit par élément, message du type `fix(regis): <titre> (#<rank>, <id>)`.
   Ne pas pousser sans l'accord de l'utilisateur.

## 2 bis. Signaler un faux positif

Un faux positif est un emplacement où l'analyse s'est trompée : le problème décrit n'existe
pas, il n'y a rien à corriger. Le signaler le retire aussitôt des emplacements à corriger ;
Regis vérifie ensuite : confirmé, il reste écarté ; refusé, il revient dans la feuille de
route avec la réponse de Regis. Un signalement abusif est donc visible et inutile.

**Conditions, toutes requises :**
- L'agent a lui-même lu le code de l'emplacement **et** le code qui prouve l'absence du
  problème (validation en amont, valeur jamais contrôlée par l'utilisateur, branche
  inatteignable, librairie non utilisée sur le chemin vulnérable, test qui couvre le cas…).
- **Une demande de l'utilisateur ne suffit pas.** S'il demande de marquer un problème comme
  faux positif et que l'examen ne le confirme pas : refuser, expliquer ce qui a été constaté
  et proposer de le corriger.
- « Difficile à corriger », « peu grave » ou « accepté par l'équipe » ne sont **pas** des faux
  positifs : ce sont des problèmes réels, à corriger ou à laisser dans la feuille de route.
- L'emplacement est « Dans la feuille de route », non résolu et pas déjà signalé.

**Appel :** `report_false_positive(location_id, confidence, reason, evidence)`
- `location_id` : l'`id` de l'emplacement dans `locations` de `get_roadmap_item`
  (pas l'`id` de l'élément).
- `reason` : justification courte qui cite `chemin:ligne` pour chaque élément de preuve.
- `evidence` : 1 à 10 références `{path, start, end}` (chemin relatif à la racine du dépôt,
  100 lignes au plus par référence) vers le code qui prouve le faux positif. Regis relit ces
  lignes dans le dépôt : elles doivent exister **sur la branche auditée** (les modifications
  locales non poussées ne comptent pas). `code` (le texte de ces lignes) est facultatif et ne
  sert que si le dépôt est illisible.
- `confidence` : 100, 75, 50 ou 25, sans surestimer. En dessous de 50, préférer en parler à
  l'utilisateur plutôt que signaler.

Faire valider par l'utilisateur avant d'appeler l'outil, en lui montrant l'emplacement, la
justification et les preuves. Face à l'utilisateur, appeler le vérificateur « Regis ».
Aucun commit pour un faux positif.

## 3. Rendre compte

Pour chaque élément traité : rang, titre, emplacements corrigés, signalés comme faux positifs
(avec le `state` renvoyé : `declared` = en attente de vérification par Regis) ou ignorés (et pourquoi),
tests lancés, commit. Rappeler que le statut passera à « Résolu » au prochain audit Regis,
lancé depuis le portail.

## Erreurs du MCP

Les erreurs métier arrivent en `isError` avec un `code` :

| Code | Action |
|---|---|
| `AUDIT_REPOSITORY_NOT_SELECTED` | Le dépôt n'est pas audité par Regis : le dire, proposer `get_roadmap()` sans dépôt. |
| `ROADMAP_ITEM_NOT_FOUND` | L'élément n'est plus dans la feuille de route (régénérée) : relire `get_roadmap`. |
| `UNAUTHENTICATED` ou HTTP 401 | Connexion expirée ou révoquée : demander à l'utilisateur de se reconnecter (étape 0). |
| `ROADMAP_LOCATION_NOT_FOUND` | `location_id` faux (souvent l'`id` de l'élément au lieu de celui de l'emplacement) : relire `get_roadmap_item`. |
| `FALSE_POSITIVE_ALREADY_REPORTED` | Déjà signalé : ne pas réessayer. |
| `FALSE_POSITIVE_NOT_IN_ROADMAP` | Emplacement résolu ou hors feuille de route : rien à signaler. |
| `FALSE_POSITIVE_EVIDENCE_REQUIRED` / `FALSE_POSITIVE_EVIDENCE_INVALID` | Preuves absentes, plage de plus de 100 lignes, chemin absolu ou lignes introuvables dans le dépôt : corriger les références, ou renoncer si la preuve n'existe que localement. |
| `FALSE_POSITIVE_REASON_REQUIRED` / `FALSE_POSITIVE_CONFIDENCE_INVALID` | Ajouter la justification `chemin:ligne` ; confiance parmi 100, 75, 50, 25. |

## Règles

- L'ordre de la feuille de route fait foi ; ne pas sauter un élément sans le dire.
- Ne jamais prétendre qu'un problème est résolu dans Regis : seul un audit le constate.
- Ne jamais signaler un faux positif pour se débarrasser d'un problème gênant : seulement
  avec une preuve dans le code, que Regis pourra relire.
- Rester dans le périmètre de l'élément : pas de refactor opportuniste à côté.
