# BUTIN

Jeu de braquage en coopération (2 à 6 joueurs) : vous pillez ensemble, vous partez avec ce que vous portez… et l'un de vous travaille pour la police.

## État actuel : prototype 0.2 (solo)

- Carte « La villa du notaire » en blocs gris
- Déplacement à la première personne
- Porter, traîner et lancer le butin (les objets lourds se traînent)
- Les objets perdent de la valeur quand ils se cognent, et peuvent casser
- Zone d'extraction derrière la camionnette et compte à rebours de 5 minutes
- Deux gardes IA : un dans la maison, un qui fait le tour du jardin
  - ils patrouillent, viennent voir quand ils entendent un bruit, et te poursuivent s'ils te voient
  - leur cône de vision est dessiné au sol (jaune : calme, orange : méfiant, rouge : poursuite)
  - un « ? » au-dessus de la tête = il a un doute ; « ! » = il t'a vu
  - les murs et les grands meubles cachent ; marcher discrètement (Ctrl) te rend plus dur à repérer
  - un objet lourd lancé dessus (la console, le vase…) l'assomme quelques secondes

## Lancer le jeu

1. Ouvre **Godot 4** (le jeu marche à partir de la 4.0 ; une version récente est conseillée).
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
| `ai/` | Gardes |
| `roles/`, `net/` | À venir : balance, multijoueur |

Les réglages d'équilibrage (durée, force, fragilité, vue et ouïe des gardes) sont tous dans `core/tuning.gd`.
