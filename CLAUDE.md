# BUTIN — consignes pour Claude

- Jeu Godot 4.7 (GDScript), projet d'un débutant francophone : commentaires, textes du jeu et messages en français.
- Game design document et liste des prérequis : documents Claude Docs « BUTIN — Game Design Document » et « BUTIN — Outils, connexions et prérequis ».
- Architecture : `core/` partie et systèmes globaux, `player/`, `loot/`, `levels/`, `ui/`, `ai/` gardes, `roles/` balance et vote, `net/` multijoueur (ENet en réseau local pour l'instant, Steam P2P via GodotSteam plus tard ; hôte autoritaire : seul l'hôte simule objets, gardes et chrono, et envoie un instantané aux invités ; tout nouveau système doit marcher en solo ET à plusieurs).
- Les valeurs d'équilibrage vont dans `core/tuning.gd`, jamais en dur ailleurs.
- Les niveaux sont construits par code : murs et sols en blocs, meubles et décor en modèles `.glb` posés avec `levels/props.gd` ; garder les scènes `.tscn` minimales.
- Commandes avec touches physiques (`physical_keycode`) pour fonctionner en AZERTY et QWERTY.
- Contenu 100 % original, assets CC0 uniquement (noter la source dans `CREDITS.md`).
