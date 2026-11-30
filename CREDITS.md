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

- **Blocky Characters** : l'extension glTF `KHR_materials_unlit` a été retirée des fichiers `.glb` (script `tools/glb_unlit_fix.py`). Godot 4.0 ne sait pas l'importer, et les personnages réagissent ainsi à l'éclairage du jeu.

## Contenu original

Le code, la villa (murs, toit, fenêtres), les modèles du butin construits en code (`loot/loot_models.gd` : piano, coffre-fort, tableau, vase, bijoux, montre, console) et les textes du jeu sont originaux.
