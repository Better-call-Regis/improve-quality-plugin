# Specs ou ADR après /improve-quality

But : garder une trace durable de ce que les corrections ont changé. Une proposition par
dépôt ayant une PR, présentée après le récapitulatif. **Rien n'est écrit sans l'accord de
l'utilisateur** ; il peut accepter, modifier ou refuser chaque proposition.

## Cas 1 — le dépôt a des specs (`specs.found` non vide, hors dossier d'ADR)

1. Retenir les éléments `corrigé` ou `partiel` dont `behavior_change` n'est pas nul : seuls
   ceux-là touchent ce que décrit une spec (règle métier, validation, message d'erreur,
   contrat d'API, exigence de sécurité). Un refactor ou une montée de version sans effet
   visible ne modifie pas une spec.
2. Pour chacun, trouver la spec concernée (lire les specs trouvées) et rédiger la
   modification au format du fichier : nouvelle exigence ou critère d'acceptation, ou
   correction d'un comportement décrit à tort. Citer la source :
   « Correction Regis #<rank> (<date>), PR <url> ».
3. Montrer les modifications proposées (fichier, avant/après). Ne jamais réécrire une spec
   au-delà de ce que la correction justifie.
4. Si aucune correction ne change de comportement : le dire, et proposer plutôt l'ADR du cas 2.

## Cas 2 — pas de specs

Proposer un ADR qui historise les corrections :

- Dossier : le dossier d'ADR existant (`specs.adr_dir`), sinon `docs/adr/`.
- Nom : numéro suivant celui des ADR existants (`0001` s'il n'y en a pas), au format du
  dossier, par ex. `docs/adr/0007-corrections-regis-<date>.md`.
- Format : celui des ADR existants s'il y en a ; sinon le modèle ci-dessous.

```markdown
# <numéro>. Corrections qualité Regis du <date>

- Statut : accepté
- Date : <date>
- PR : <url>

## Contexte

Regis, le responsable qualité qui audite le code, a classé les problèmes de ce dépôt dans
sa feuille de route. Ce lot corrige les <n> premiers, dans l'ordre de priorité.

## Décisions

| # | Niveau | Type | Problème | Correction retenue |
|---|---|---|---|---|
| <rank> | <priority_level> | <kind> | <title> | <summary> |

<Pour chaque correction qui change un comportement ou impose une règle durable
(dépendance minimale, validation obligatoire, interdiction d'un motif), un paragraphe :
la règle à respecter désormais et pourquoi.>

## Écartés

- Faux positifs signalés à Regis : <emplacement> — <justification courte>
- Non corrigés : <élément> — <raison>

## Conséquences

<Ce que les développeurs doivent savoir pour ne pas réintroduire ces problèmes.>
```

## Appliquer ce qui est accepté

Committer sur la branche de la PR du dépôt (`regis/improve-quality-<date>`), par exemple
via un worktree de cette branche : `docs(specs): <résumé> (Regis <date>)` ou
`docs(adr): corrections Regis du <date>`, puis pousser (sans `--force`). Ajouter dans la
description de la PR une ligne « Specs mises à jour : … » ou « ADR : <chemin> ».
Une proposition refusée n'est pas écrite ailleurs.
