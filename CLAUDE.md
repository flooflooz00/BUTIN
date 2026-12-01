# BUTIN — consignes pour Claude

- Jeu Godot 4.7 (GDScript), projet d'un débutant francophone : commentaires, textes du jeu et messages en français.
- Game design document et liste des prérequis : documents Claude Docs « BUTIN — Game Design Document » et « BUTIN — Outils, connexions et prérequis ».
- Architecture : `core/` partie et systèmes globaux, `player/`, `loot/`, `levels/`, `ui/`, `ai/` gardes, `roles/` balance et vote, `net/` multijoueur (ENet en réseau local pour l'instant, Steam P2P via GodotSteam plus tard ; hôte autoritaire : seul l'hôte simule objets, gardes et chrono, et envoie un instantané aux invités ; tout nouveau système doit marcher en solo ET à plusieurs).
- Les valeurs d'équilibrage vont dans `core/tuning.gd`, jamais en dur ailleurs.
- Les niveaux sont construits par code : murs et sols en blocs, meubles et décor en modèles `.glb` posés avec `levels/props.gd` ; garder les scènes `.tscn` minimales.
- Graphismes : tous les modèles sont originaux, construits par scripts Blender dans `tools/blender/` (palette et formes communes dans `commun.py`), Blender lancé sans fenêtre ; un nouveau modèle suit le même style (formes trapues arrondies, couleurs franches, face avant vers -Y dans Blender). Godot transforme en collision un objet dont le nom finit par « Col », « -col », « -rigid »… : leurs `.import` ont `nodes/use_name_suffixes=false`, à remettre pour chaque nouveau modèle.
- Commandes avec touches physiques (`physical_keycode`) pour fonctionner en AZERTY et QWERTY.
- Contenu 100 % original ; les seuls assets externes (sons) sont CC0, avec leur source dans `CREDITS.md`.
- Tests : `tests/` (scripts SceneTree lancés avec `--headless -s res://tests/<nom>.gd`, et `net_host.gd` + `net_client.gd` ensemble pour le réseau) ; `tests/lancer_tests.ps1` les lance tous. Les relancer après chaque changement, et ajouter un test pour chaque nouveau système.
