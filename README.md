# BUTIN

Jeu de braquage en coopération (2 à 6 joueurs) : vous pillez ensemble, vous partez avec ce que vous portez… et l'un de vous travaille pour la police.

## État actuel : prototype 0.1 (solo)

- Carte « La villa du notaire » en blocs gris
- Déplacement à la première personne
- Porter, traîner et lancer le butin (les objets lourds se traînent)
- Les objets perdent de la valeur quand ils se cognent, et peuvent casser
- Zone d'extraction derrière la camionnette et compte à rebours de 5 minutes
- Bus de bruit prêt pour les futurs gardes

## Lancer le jeu

1. Ouvre **Godot 4** (version 4.3 ou plus récente).
2. Clique sur **Importer**, choisis le fichier `project.godot` de ce dossier.
3. Appuie sur **F5** (ou le bouton ▶ en haut à droite).

## Commandes

| Touche | Action |
| --- | --- |
| Z Q S D | Se déplacer |
| Maj | Courir (bruyant) |
| Ctrl | Marcher discrètement |
| Espace | Sauter |
| Clic gauche maintenu | Porter / traîner un objet |
| Clic droit | Lancer l'objet porté |
| F (dans la zone verte) | Partir avec le butin |
| Échap | Libérer la souris |
| Entrée | Rejouer après la fin |

## Organisation du code

| Dossier | Contenu |
| --- | --- |
| `core/` | Gestion de la partie, commandes, bruit, réglages (`tuning.gd`) |
| `player/` | Joueur |
| `loot/` | Objets de butin |
| `levels/` | Cartes |
| `ui/` | Interface |
| `ai/`, `roles/`, `net/` | À venir : gardes, balance, multijoueur |

Les réglages d'équilibrage (durée, force, fragilité) sont tous dans `core/tuning.gd`.
