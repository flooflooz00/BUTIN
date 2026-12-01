# Rend l'icône de BUTIN (le sac de butin du logo) en image PNG à fond transparent.
#
# Usage (sans ouvrir Blender) :
#   blender.exe --background --factory-startup --python tools/blender/logo.py -- <dossier_du_projet>
# Résultat : icon.png à la racine du projet (icône de la fenêtre et de BUTIN.exe).

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403
import decor  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
project = argv[0] if argv else os.getcwd()

reset()
w, h, d = decor.PROPS["logoBag"]
decor.build("logoBag", w, h, d)
preview_setup((0.0, -3.1, 1.0), (0.0, 0.0, 0.56), lens=72)
scene = bpy.context.scene
scene.render.film_transparent = True
scene.view_settings.view_transform = "Standard" # Couleurs franches, sans délavage.
scene.render.resolution_x = 512
scene.render.resolution_y = 512
# Une lumière d'appoint devant, pour que le jaune éclate.
fill_data = bpy.data.lights.new("Appoint", "AREA")
fill_data.energy = 60.0
fill = bpy.data.objects.new("Appoint", fill_data)
bpy.context.collection.objects.link(fill)
fill.location = (-1.2, -2.4, 1.8)
fill.rotation_euler = (math.radians(55), 0, math.radians(-25))
render(os.path.join(project, "icon.png"))
print("ICONE OK")
