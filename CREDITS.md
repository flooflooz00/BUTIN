# Crédits

Tous les assets externes sont sous licence **CC0** (domaine public) : utilisation libre, y compris commerciale, sans obligation de citer. On les cite quand même, par reconnaissance.

| Dossier | Pack | Auteur | Source | Licence |
| --- | --- | --- | --- | --- |
| `assets/kenney_furniture/` | Furniture Kit 2.0 | Kenney | https://kenney.nl/assets/furniture-kit | CC0 |
| `assets/kenney_cars/` | Car Kit | Kenney | https://kenney.nl/assets/car-kit | CC0 |
| `assets/kenney_nature/` | Nature Kit | Kenney | https://kenney.nl/assets/nature-kit | CC0 |
| `assets/kenney_characters/` | Blocky Characters 2.0 | Kenney | https://kenney.nl/assets/blocky-characters | CC0 |
| `assets/kenney_impact_sounds/` | Impact Sounds | Kenney | https://kenney.nl/assets/impact-sounds | CC0 |
| `assets/kenney_interface_sounds/` | Interface Sounds | Kenney | https://kenney.nl/assets/interface-sounds | CC0 |

Le fichier de licence d'origine est conservé dans chaque dossier (`License.txt`).

## Modifications

- **Blocky Characters** : l'extension glTF `KHR_materials_unlit` a été retirée des fichiers `.glb` (script `tools/glb_unlit_fix.py`). Ainsi les personnages réagissent à l'éclairage du jeu comme le reste du décor (et Godot 4.0 ne savait pas importer cette extension).

## Contenu original

Le code, la villa (murs, toit, fenêtres), les modèles du butin construits en code (`loot/loot_models.gd` : piano, coffre-fort, tableau, vase, bijoux, montre, console) et les textes du jeu sont originaux.

Le braqueur BUTIN (`assets/butin_characters/braqueur.glb`) est original : il est construit par le script Blender `tools/blender/braqueur.py` (relancer ce script pour le modifier ou le régénérer). Les gardes utilisent encore un personnage Kenney (Blocky Characters).
