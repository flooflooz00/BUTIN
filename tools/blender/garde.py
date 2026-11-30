# Construit le garde BUTIN dans Blender et l'exporte pour Godot (avec un rendu d'aperçu si demandé).
#
# Usage (sans ouvrir Blender) :
#   blender.exe --background --factory-startup --python tools/blender/garde.py -- <dossier_du_projet> [apercu.png]
#
# Mêmes articulations que le braqueur (Bassin, Tete, BrasG, BrasD, JambeG, JambeD) :
# Godot l'anime avec le même code. Le garde tient sa lampe torche dans la main droite.
#
# Contenu 100 % original (CC0, voir CREDITS.md).

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403

R = math.radians
UNIFORME = (0.07, 0.10, 0.26)
CHEMISE = (0.55, 0.70, 0.88)
MOUSTACHE = (0.30, 0.16, 0.07)

HANCHES = 0.82
EPAULES = 1.40
COU = 1.48
LONGUEUR_BRAS = 0.56


def build(prefix="", offset=(0, 0, 0)):
    p = prefix
    uniforme = material("Uniforme", UNIFORME, roughness=0.8)
    chemise = material("Chemise", CHEMISE)
    peau = material("Peau", PEAU)
    noir = material("Noir", NOIR)
    or_ = material("Or", OR, roughness=0.3, metallic=1.0)

    root = pivot(p + "Garde")
    bassin = pivot(p + "Bassin", (0, 0, HANCHES), root)

    # Corps : chemise bleu clair, veste d'uniforme, petit ventre, ceinturon.
    box(p + "Torse", (0.52, 0.34, 0.62), (0, 0, 1.12), uniforme, bassin, bevel=0.06)
    box(p + "Ventre", (0.44, 0.16, 0.36), (0, -0.16, 1.0), uniforme, bassin, bevel=0.08)
    box(p + "Col_de_chemise", (0.26, 0.06, 0.16), (0, -0.165, 1.36), chemise, bassin, bevel=0.02)
    box(p + "Cravate", (0.07, 0.03, 0.2), (0, -0.2, 1.28), noir, bassin, bevel=0.01)
    box(p + "Ceinturon", (0.56, 0.38, 0.08), (0, -0.01, 0.86), noir, bassin, bevel=0.02)
    box(p + "Boucle", (0.1, 0.03, 0.07), (0, -0.2, 0.86), or_, bassin, bevel=0.01)
    box(p + "Insigne", (0.08, 0.02, 0.1), (0.15, -0.18, 1.26), or_, bassin, bevel=0.01)
    box(p + "Talkie", (0.07, 0.05, 0.14), (-0.2, -0.2, 0.92), noir, bassin, bevel=0.015)
    for side in (-1, 1):
        box(p + "Epaulette%d" % side, (0.14, 0.3, 0.04), (side * 0.22, 0, 1.43), uniforme, bassin, bevel=0.015)

    # Tête : visage, gros nez, grosse moustache, casquette à insigne.
    tete = pivot(p + "Tete", (0, 0, COU), bassin)
    box(p + "Visage", (0.42, 0.40, 0.42), (0, 0, COU + 0.22), peau, tete, bevel=0.1)
    ball(p + "Nez", 0.06, (0, -0.22, COU + 0.22), peau, tete, scale=(1, 0.8, 1))
    box(p + "Moustache", (0.26, 0.06, 0.07), (0, -0.215, COU + 0.15), material("Moustache", MOUSTACHE), tete, bevel=0.03)
    for side in (-1, 1):
        box(p + "Oeil%d" % side, (0.07, 0.02, 0.07), (side * 0.09, -0.205, COU + 0.29), material("Yeux", BLANC), tete, bevel=0.01)
        box(p + "Pupille%d" % side, (0.035, 0.012, 0.04), (side * 0.09, -0.215, COU + 0.285), noir, tete, bevel=0)
        # Sourcils froncés : il ne rigole pas.
        box(p + "Sourcil%d" % side, (0.1, 0.02, 0.025), (side * 0.09, -0.21, COU + 0.35), material("Moustache", MOUSTACHE), tete,
            bevel=0, rotation=(0, R(side * 12), 0))
    box(p + "Casquette", (0.46, 0.44, 0.14), (0, 0.01, COU + 0.47), uniforme, tete, bevel=0.05)
    box(p + "Visiere", (0.38, 0.16, 0.03), (0, -0.26, COU + 0.41), noir, tete, bevel=0.015)
    box(p + "Badge", (0.08, 0.02, 0.07), (0, -0.225, COU + 0.48), or_, tete, bevel=0.01)

    # Bras (longueur normale), mains nues, lampe torche dans la main droite.
    for name, side in (("BrasG", 1), ("BrasD", -1)):
        x = side * 0.32
        epaule = pivot(p + name, (x, 0, EPAULES), bassin)
        ball(p + name + "_epaule", 0.09, (x, 0, EPAULES), uniforme, epaule)
        cylinder(p + name + "_manche", 0.065, LONGUEUR_BRAS, (x, 0, EPAULES - LONGUEUR_BRAS / 2), uniforme, epaule)
        box(p + name + "_main", (0.12, 0.13, 0.14), (x, 0, EPAULES - LONGUEUR_BRAS - 0.07), peau, epaule, bevel=0.04)
        if name == "BrasD":
            torch_z = EPAULES - LONGUEUR_BRAS - 0.08
            cylinder(p + "Lampe", 0.035, 0.26, (x, -0.08, torch_z), noir, epaule, segments=10, rotation=(R(90), 0, 0))
            cylinder(p + "Verre", 0.045, 0.03, (x, -0.22, torch_z), material("Verre_lampe", CREME, emission=4.0), epaule,
                     segments=10, rotation=(R(90), 0, 0))

    # Jambes et chaussures noires.
    for name, side in (("JambeG", 1), ("JambeD", -1)):
        x = side * 0.13
        hanche = pivot(p + name, (x, 0, HANCHES), root)
        box(p + name + "_jambe", (0.19, 0.21, HANCHES - 0.1), (x, 0, (HANCHES - 0.1) / 2 + 0.1), uniforme, hanche, bevel=0.03)
        box(p + name + "_chaussure", (0.2, 0.32, 0.11), (x, -0.05, 0.055), noir, hanche, bevel=0.04)

    root.location = offset
    return root


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    project = argv[0] if argv else os.getcwd()
    preview = argv[1] if len(argv) > 1 else ""

    reset()
    root = build()
    export_glb(root, os.path.join(project, "assets", "butin_characters", "garde.glb"))
    print("EXPORT OK")

    if preview:
        # Le garde à côté d'un braqueur, pour comparer les silhouettes.
        import braqueur  # noqa: F401  (le script construit et exporte le braqueur à l'import)
        reset()
        build("", (0.6, 0, 0))
        r = braqueur.build("B_", (-0.6, 0.0, 0.0), player=1)
        box("Sol", (8, 8, 0.05), (0, 0, -0.025), material("Sol", (0.30, 0.16, 0.08)), None, bevel=0)
        preview_setup((1.2, -4.2, 1.6), (0.0, 0.0, 1.0), lens=45)
        render(preview)
        print("APERCU OK")


main()
