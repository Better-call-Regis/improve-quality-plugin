---
name: improve-quality
description: Corrige en lot les problèmes prioritaires de la feuille de route Regis (toute la feuille de route par défaut), un sous-agent par dépôt, ouvre une PR par dépôt avec le détail des corrections, signale les faux positifs validés, puis donne un récapitulatif et propose de mettre à jour les specs ou d'historiser les corrections dans un ADR. À lancer par la commande improve-quality.
argument-hint: "[nombre] [--repo propriétaire/nom]... [--base branche] [--draft]"
disable-model-invocation: true
---

# /improve-quality — corriger la feuille de route Regis en lot

Ce skill orchestre. Les règles de correction et de faux positifs sont celles du skill `regis`
(sections 2 et 2 bis) : les appliquer telles quelles, sans les assouplir.

## Paramètres

Lus dans les arguments de la commande ou dans la demande de l'utilisateur :

| Paramètre | Défaut | Effet |
|---|---|---|
| `nombre` | tous | Les N premiers éléments de la feuille de route, dans l'ordre de Regis, tous dépôts confondus. |
| `--repo propriétaire/nom` (répétable) | tous les dépôts | Limite aux dépôts cités ; `nombre` s'applique après ce filtre. |
| `--base branche` | branche par défaut du dépôt distant | Branche de départ et cible des PR. |
| `--draft` | non | Ouvre les PR en brouillon. |

## 1. Préparer

1. Vérifier le MCP `regis` (skill `regis`, étape 0). S'il manque, s'arrêter.
2. `get_roadmap()` (ou `get_roadmap(repository)` si un seul `--repo`). Si la feuille de route est
   vide ou jamais générée, le dire et s'arrêter.
3. Garder les éléments à traiter : ordre de Regis, filtre `--repo`, puis les `nombre` premiers.
   Écarter un élément dont tous les emplacements sont résolus ou signalés comme faux positifs.
4. Regrouper par `repository`.
5. Trouver le clone local de chaque dépôt : le dossier courant et ses sous-dossiers jusqu'à
   3 niveaux, en comparant `git remote get-url origin` à `propriétaire/nom` (SSH ou HTTPS,
   GitHub ou GitLab). Pour un dépôt introuvable :
   1. **Demander à l'utilisateur le chemin** de son clone (en une seule question qui liste
      tous les dépôts introuvables). Vérifier le chemin donné (remote `origin` qui correspond) ;
      s'il ne correspond pas, le dire et redemander.
   2. Si l'utilisateur répond que le dépôt n'est pas sur la machine, **demander s'il faut le
      cloner**, et où (défaut : à côté des autres clones). Cloner seulement sur son accord.
   3. Sans chemin ni clone accepté, exclure le dépôt et le noter dans le récapitulatif.
6. Vérifier l'outil de PR : `gh` (GitHub) ou `glab` (GitLab), authentifié (`gh auth status`).
   Sans lui, les sous-agents committent et poussent, et le récapitulatif donne les liens de
   création de PR.
7. Présenter le plan et **attendre l'accord de l'utilisateur** : par dépôt, le chemin local,
   la branche de base, le nombre d'éléments et les 3 premiers (rang, niveau, titre) ; le total.
   Prévenir si le lot est gros (plus de 20 éléments dans un dépôt) : proposer de réduire
   `nombre`. Cet accord vaut pour les commits, le push et l'ouverture des PR de ce lot,
   jamais pour un merge.

## 2. Lancer un sous-agent par dépôt

- **Plusieurs dépôts** : un sous-agent par dépôt, lancés **en parallèle** si l'outil hôte le
  permet (Claude Code : outil Agent ; Codex et autres : leurs sous-agents). Sans sous-agents,
  traiter les dépôts l'un après l'autre en appliquant la même consigne.
- **Un seul dépôt** : un sous-agent quand même si possible, pour garder le contexte principal
  léger ; sinon dans la session.
- Chaque sous-agent reçoit **tout** le contenu de `references/worker.md` (même dossier que ce
  skill), complété par : le dépôt, son chemin local, la branche de base, `--draft`, la date
  du jour et la liste ordonnée des éléments (`id`, `rank`, `title`, `kind`, `priority_level`).
  Le sous-agent ne voit pas cette conversation : tout ce dont il a besoin est dans ce message.
- Attendre tous les rapports. Un sous-agent en échec n'arrête pas les autres : noter son
  dépôt en échec avec la raison.

## 3. Faux positifs à valider

Les sous-agents ne signalent rien eux-mêmes : ils renvoient des **candidats** avec leurs
preuves. Les présenter à l'utilisateur, groupés par dépôt : élément, emplacement
(`chemin:ligne`), justification, preuves, confiance. Pour chaque candidat accepté, appeler
`report_false_positive` (skill `regis`, section 2 bis) et noter le `state` renvoyé.
Candidat refusé : le laisser dans la feuille de route et le noter. Si l'outil
`report_false_positive` n'existe pas sur le serveur, lister les candidats pour un signalement
depuis le portail.

## 4. Récapitulatif

Suivre `references/recap.md`. Chiffres tirés des rapports des sous-agents et des appels
`report_false_positive`, jamais estimés.

## 5. Specs ou ADR

Pour chaque dépôt qui a une PR, suivre `references/specs-adr.md` : proposer à l'utilisateur
de mettre à jour les specs du dépôt, ou, s'il n'en a pas, d'ajouter un ADR qui historise les
corrections. Rien n'est écrit sans son accord ; ce qui est accepté est committé et poussé
sur la branche de la PR du dépôt.

## Règles

- Ordre de Regis respecté dans chaque dépôt ; pas d'élément ajouté hors de la sélection.
- Jamais de merge, jamais de push sur la branche de base, jamais de `--force`.
- Ne jamais dire qu'un problème est résolu dans Regis : la PR le corrige, le prochain audit
  le constate.
- Une seule PR par dépôt et par lancement ; relancer la commande crée une nouvelle branche.
