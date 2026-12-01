# Construit le chien de garde BUTIN dans Blender et l'exporte pour Godot.
#
# Usage (sans ouvrir Blender) :
#   blender.exe --background --factory-startup --python tools/blender/chien.py -- <dossier_du_projet> [apercu.png]
#
# Articulations (animées par le code de Godot, ai/dog.gd) : Tete, Queue,
# PatteAVG, PatteAVD (avant), PatteARG, PatteARD (arrière).
# Le chien regarde vers -Y dans Blender (vers +Z dans Godot).
#
# Contenu 100 % original (CC0, voir CREDITS.md).

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403

R = math.radians
PELAGE = (0.66, 0.40, 0.18)     # Fauve, façon boxer
VENTRE = (0.93, 0.84, 0.66)
MUSEAU = (0.08, 0.06, 0.06)

BODY_Z = 0.5      # Hauteur du dos
BODY_LEN = 0.75
LEG_LEN = 0.36


def build(offset=(0, 0, 0)):
    pelage = material("Pelage", PELAGE, roughness=0.85)
    ventre = material("Ventre", VENTRE, roughness=0.85)
    noir = material("Truffe", MUSEAU, roughness=0.4)
    root = pivot("Chien")

    # Corps trapu, poitrail clair.
    box("Corps", (0.34, BODY_LEN, 0.3), (0, 0, BODY_Z - 0.1), pelage, root, bevel=0.08)
    box("Poitrail", (0.28, 0.2, 0.28), (0, -BODY_LEN / 2 + 0.05, BODY_Z - 0.14), ventre, root, bevel=0.07)
    # Collier rouge et médaille dorée.
    box("Collier", (0.3, 0.12, 0.06), (0, -BODY_LEN / 2 - 0.02, BODY_Z + 0.04), material("Collier", ROUGE), root, bevel=0.02)
    cylinder("Medaille", 0.035, 0.012, (0, -BODY_LEN / 2 - 0.09, BODY_Z - 0.02), material("Or", OR, roughness=0.3, metallic=1.0), root,
             segments=10, rotation=(R(90), 0, 0))

    # Tête (articulée au cou) : crâne, museau noir, truffe, oreilles tombantes, yeux.
    tete = pivot("Tete", (0, -BODY_LEN / 2 - 0.02, BODY_Z + 0.05), root)
    hz = BODY_Z + 0.16
    hy = -BODY_LEN / 2 - 0.12
    box("Crane", (0.26, 0.24, 0.24), (0, hy, hz), pelage, tete, bevel=0.07)
    box("Museau", (0.17, 0.14, 0.12), (0, hy - 0.16, hz - 0.05), material("Museau", (0.30, 0.18, 0.10), roughness=0.8), tete, bevel=0.04)
    ball("Truffe", 0.035, (0, hy - 0.235, hz - 0.01), noir, tete)
    box("Machoire", (0.13, 0.12, 0.04), (0, hy - 0.14, hz - 0.12), ventre, tete, bevel=0.015)
    for side in (-1, 1):
        box("Oreille%d" % side, (0.07, 0.04, 0.14), (side * 0.13, hy + 0.03, hz + 0.02), material("Oreilles", (0.40, 0.22, 0.10)), tete,
            bevel=0.02, rotation=(0, R(side * 20), 0))
        box("Oeil%d" % side, (0.045, 0.02, 0.045), (side * 0.065, hy - 0.12, hz + 0.05), material("Yeux", BLANC), tete, bevel=0.008)
        box("Pupille%d" % side, (0.022, 0.012, 0.03), (side * 0.065, hy - 0.13, hz + 0.045), noir, tete, bevel=0)
        # Sourcils clairs : l'air sérieux du chien de garde.
        box("Sourcil%d" % side, (0.05, 0.02, 0.015), (side * 0.065, hy - 0.12, hz + 0.085), ventre, tete, bevel=0, rotation=(0, R(side * -15), 0))

    # Queue (articulée à sa base), dressée.
    queue = pivot("Queue", (0, BODY_LEN / 2 - 0.02, BODY_Z - 0.02), root)
    cylinder("Queue_poils", 0.03, 0.26, (0, BODY_LEN / 2 + 0.06, BODY_Z + 0.08), pelage, queue, segments=6, rotation=(R(-35), 0, 0))

    # Pattes (articulées à l'épaule et à la hanche), pieds blancs.
    for name, side, y in (("PatteAVG", 1, -BODY_LEN / 2 + 0.12), ("PatteAVD", -1, -BODY_LEN / 2 + 0.12),
                          ("PatteARG", 1, BODY_LEN / 2 - 0.12), ("PatteARD", -1, BODY_LEN / 2 - 0.12)):
        x = side * 0.11
        hanche = pivot(name, (x, y, BODY_Z - 0.16), root)
        box(name + "_jambe", (0.09, 0.1, LEG_LEN), (x, y, BODY_Z - 0.16 - LEG_LEN / 2 + 0.02), pelage, hanche, bevel=0.025)
        box(name + "_pied", (0.1, 0.13, 0.06), (x, y - 0.02, 0.03), ventre, hanche, bevel=0.02)

    root.location = offset
    return root


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    project = argv[0] if argv else os.getcwd()
    preview = argv[1] if len(argv) > 1 else ""

    reset()
    root = build()
    export_glb(root, os.path.join(project, "assets", "butin_characters", "chien.glb"))
    print("EXPORT OK")

    if preview:
        reset()
        build((0, 0, 0))
        box("Sol", (6, 6, 0.05), (0, 0, -0.025), material("Herbe", (0.18, 0.35, 0.16)), None, bevel=0)
        preview_setup((1.3, -1.8, 0.9), (0.0, -0.1, 0.4), lens=45)
        render(preview)
        print("APERCU OK")


if __name__ == "__main__":
    main()
