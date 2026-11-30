# Récapitulatif de /improve-quality

Chiffres tirés des rapports JSON des sous-agents et des réponses de `report_false_positive`.
Une valeur inconnue s'écrit « ? », jamais estimée.

Définitions :
- **Problème résolu dans une PR** : élément au résultat `corrigé` (tous ses emplacements à
  traiter corrigés). `partiel` est compté à part.
- **Emplacements corrigés** : somme de `locations_fixed`.
- **Faux positifs** : candidats proposés, acceptés par l'utilisateur et signalés à Regis
  (avec leur `state`, `declared` = en attente de vérification), refusés par l'utilisateur.

## Modèle

```markdown
## Regis — récapitulatif du <date>

**<résolus> problèmes résolus dans <nb PR> PR**, sur <traités> traités
(<partiels> partiels, <non corrigés> non corrigés), <emplacements> emplacements corrigés.
Faux positifs : <signalés> signalés à Regis, <refusés> écartés par vous.

| Dépôt | PR | Résolus | Partiels | Non corrigés | Faux positifs signalés | Tests |
|---|---|---|---|---|---|---|
| propriétaire/nom | [#12](url) | 5 | 1 | 1 | 2 | vert |
| **Total** | <nb PR> | … | … | … | … | |

Par type : bugs <n>, maintenabilité <n>, failles du code <n>, librairies <n>.
Par niveau : critique-urgent <n>, urgent <n>, normal <n>, bas <n>, très bas <n>.

### À regarder
- <dépôt> : <élément non corrigé ou partiel> — <raison>
- <dépôt> : tests déjà rouges avant les corrections (<détail>)
- <dépôt> : échec du sous-agent — <raison>

### Suite
- Relire et merger les PR ; le prochain audit Regis passera les problèmes à « Résolu ».
- Faux positifs en attente de la vérification de Regis : <n>.
```

Garder le tableau même pour un seul dépôt. Omettre « À regarder » s'il est vide.
