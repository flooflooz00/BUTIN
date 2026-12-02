# Crédits

## Graphismes : 100 % originaux

Tous les modèles 3D du jeu sont originaux, faits pour BUTIN dans le même style. Ils sont construits par des scripts Blender (dossier `tools/blender/`) : pour en modifier un, on change son script et on le relance.

| Dossier | Contenu | Script |
| --- | --- | --- |
| `assets/butin_characters/` | Le braqueur, le garde et le chien | `braqueur.py`, `garde.py`, `chien.py` |
| `assets/butin_props/` | Meubles, végétation, clôture, camionnette | `decor.py` |
| `assets/butin_loot/` | Le butin (piano, coffre-fort, tableau, vase…) | `decor.py` |

Le code, la villa (murs, toit, fenêtres), le filtre visuel (`core/style_butin.gdshader`) et les textes du jeu sont aussi originaux, ainsi que la musique (composée note par note et calculée par `tools/musique/compose.py`, enregistrée dans `assets/butin_music/`), la sirène de l'alarme et les aboiements du chien (calculés par le jeu lui-même).

## Sons

Les sons viennent de packs sous licence **CC0** (domaine public) : utilisation libre, y compris commerciale, sans obligation de citer. On les cite quand même, par reconnaissance.

| Dossier | Pack | Auteur | Source | Licence |
| --- | --- | --- | --- | --- |
| `assets/kenney_impact_sounds/` | Impact Sounds | Kenney | https://kenney.nl/assets/impact-sounds | CC0 |
| `assets/kenney_interface_sounds/` | Interface Sounds | Kenney | https://kenney.nl/assets/interface-sounds | CC0 |

Le fichier de licence d'origine est conservé dans chaque dossier (`License.txt`).
