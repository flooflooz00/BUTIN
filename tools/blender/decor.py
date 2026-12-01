# Construit tout le décor et le butin de BUTIN dans Blender, et les exporte pour Godot.
#
# Usage (sans ouvrir Blender) :
#   blender.exe --background --factory-startup --python tools/blender/decor.py -- <dossier_du_projet> [planche.png] [nom]
#   (avec un nom, seul ce modèle est reconstruit ; la planche montre tous les modèles côte à côte)
#
# Chaque modèle est construit à sa taille finale, en mètres, dans la boîte
# largeur (x) × profondeur (y) × hauteur (z), sa face avant vers -Y (vers +Z dans Godot).
# Les tailles reprennent celles des anciens modèles : le plan de la villa ne change pas.
#
# Contenu 100 % original (CC0, voir CREDITS.md).

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from commun import *  # noqa: E402,F403

R = math.radians


def m(name, color, **kw):
    return material(name, color, **kw)


# =====================================================================================
#  Meubles
# =====================================================================================

def rugRound(root, w, h, d):
    cylinder("Tapis", w / 2, h, (0, 0, h / 2), m("Tapis_bordeaux", BORDEAUX), root, segments=24, bevel=0)
    cylinder("Anneau", w * 0.36, h, (0, 0, h / 2 + 0.002), m("Tapis_moutarde", MOUTARDE), root, segments=24, bevel=0)
    cylinder("Centre", w * 0.2, h, (0, 0, h / 2 + 0.004), m("Tapis_bordeaux", BORDEAUX), root, segments=24, bevel=0)


def rugRectangle(root, w, h, d):
    box("Tapis", (w, d, h), (0, 0, h / 2), m("Tapis_canard", BLEU_CANARD), root, bevel=0)
    box("Bordure", (w - 0.2, d - 0.2, h), (0, 0, h / 2 + 0.002), m("Tapis_moutarde", MOUTARDE), root, bevel=0)
    box("Milieu", (w - 0.4, d - 0.4, h), (0, 0, h / 2 + 0.004), m("Tapis_canard", BLEU_CANARD), root, bevel=0)


def rugDoormat(root, w, h, d):
    box("Paillasson", (w, d, h), (0, 0, h / 2), m("Coco", (0.58, 0.40, 0.18)), root, bevel=0)
    text("Bienvenue", "BIENVENUE", 0.13, (0, 0, h + 0.002), m("Bois_fonce", BOIS_FONCE), root,
         rotation=(0, 0, 0), extrude=0.002)


def desk(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    box("Plateau", (w, d, 0.07), (0, 0, h - 0.035), bois, root)
    box("Cuir", (w * 0.7, d * 0.6, 0.01), (0, -0.02, h + 0.002), m("Cuir_vert", VERT_SAPIN), root, bevel=0.003)
    for side in (-1, 1):
        x = side * (w / 2 - w * 0.15)
        box("Caisson", (w * 0.28, d * 0.92, h - 0.07), (x, 0, (h - 0.07) / 2), bois, root)
        for i in range(3):
            z = 0.15 + i * (h - 0.25) / 3
            box("Tiroir", (w * 0.24, 0.03, (h - 0.3) / 3 - 0.02), (x, -d * 0.46 - 0.01, z + 0.08),
                m("Bois_clair", BOIS_CLAIR), root, bevel=0.01)
            ball("Bouton", 0.022, (x, -d * 0.46 - 0.04, z + 0.08), m("Or", OR, roughness=0.3, metallic=1.0), root)
    box("Panneau", (w * 0.45, 0.04, h * 0.6), (0, d * 0.4, h - 0.07 - h * 0.3), bois, root)


def chairDesk(root, w, h, d):
    noir = m("Gris_fonce", GRIS_FONCE)
    cuir = m("Cuir_bordeaux", BORDEAUX, roughness=0.5)
    for i in range(5):
        a = 2 * math.pi * i / 5
        r = w * 0.22
        box("Pied", (0.05, w * 0.42, 0.04), (math.sin(a) * r, math.cos(a) * r, 0.07), noir, root, rotation=(0, 0, -a))
        ball("Roulette", 0.035, (math.sin(a) * w * 0.42, math.cos(a) * w * 0.42, 0.035), noir, root)
    cylinder("Tige", 0.035, 0.42, (0, 0, 0.3), m("Inox", INOX, roughness=0.3, metallic=1.0), root)
    box("Assise", (w * 0.8, d * 0.8, 0.12), (0, -0.02, 0.56), cuir, root, bevel=0.05)
    box("Dossier", (w * 0.78, 0.14, h - 0.68), (0, d * 0.36, 0.62 + (h - 0.68) / 2), cuir, root, bevel=0.06)
    for side in (-1, 1):
        box("Accoudoir", (0.06, d * 0.55, 0.05), (side * w * 0.42, 0.0, 0.78), noir, root)
        box("Support", (0.05, 0.05, 0.18), (side * w * 0.42, 0.0, 0.68), noir, root)


def chair(root, w, h, d):
    bois = m("Bois_clair", BOIS_CLAIR)
    seat = 0.46
    box("Assise", (w, d, 0.05), (0, 0, seat), bois, root)
    box("Coussin", (w * 0.85, d * 0.8, 0.05), (0, -0.01, seat + 0.045), m("Coussin_rouge", ROUGE), root, bevel=0.02)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.05, 0.05, seat), (x * (w / 2 - 0.035), y * (d / 2 - 0.035), seat / 2), bois, root, bevel=0.01)
        box("Montant", (0.05, 0.05, h - seat), (x * (w / 2 - 0.035), d / 2 - 0.035, seat + (h - seat) / 2), bois, root, bevel=0.01)
    for z in (h - 0.08, h - 0.28):
        box("Barreau", (w - 0.04, 0.04, 0.09), (0, d / 2 - 0.035, z), bois, root, bevel=0.01)


def tableCloth(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.08, 0.08, h - 0.05), (x * (w / 2 - 0.12), y * (d / 2 - 0.12), (h - 0.05) / 2), bois, root, bevel=0.015)
    box("Plateau", (w - 0.04, d - 0.04, 0.05), (0, 0, h - 0.04), bois, root)
    box("Nappe", (w, d, 0.03), (0, 0, h - 0.005), m("Nappe", CREME), root, bevel=0.01)
    box("Jupe", (w + 0.02, d + 0.02, 0.22), (0, 0, h - 0.12), m("Nappe", CREME), root, bevel=0.01)
    box("Liseré", (w + 0.03, d + 0.03, 0.04), (0, 0, h - 0.2), m("Liseré_rouge", ROUGE), root, bevel=0.01)


def tableCoffee(root, w, h, d):
    bois = m("Bois_clair", BOIS_CLAIR)
    box("Plateau", (w, d, 0.07), (0, 0, h - 0.035), bois, root, bevel=0.03)
    box("Etagere", (w - 0.12, d - 0.12, 0.04), (0, 0, 0.12), bois, root)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.07, 0.07, h - 0.07), (x * (w / 2 - 0.08), y * (d / 2 - 0.08), (h - 0.07) / 2), bois, root, bevel=0.015)
    for i, color in enumerate((ROUGE, BLEU_CANARD, MOUTARDE)):
        box("Magazine", (0.32, 0.24, 0.02), (-w * 0.25 + i * 0.03, 0.05 - i * 0.02, 0.15 + i * 0.02),
            m("Magazine_%d" % i, color), root, bevel=0.004, rotation=(0, 0, R(8 * i - 6)))


def _lamp_shade(root, radius_bottom, radius_top, height, z):
    cylinder("Abat_jour", radius_bottom, height, (0, 0, z), m("Abat_jour", CREME, emission=1.2), root,
             segments=12, radius_top=radius_top)


def lampRoundTable(root, w, h, d):
    cylinder("Pied", 0.1, 0.04, (0, 0, 0.02), m("Or", OR, roughness=0.3, metallic=1.0), root, segments=12)
    lathe("Vase", [(0.06, 0.04), (0.11, 0.14), (0.1, 0.28), (0.03, 0.38), (0.02, 0.45)], (0, 0, 0),
          m("Ceramique", BLEU_CANARD, roughness=0.4), root)
    _lamp_shade(root, w / 2, w * 0.3, 0.24, h - 0.12)


def lampRoundFloor(root, w, h, d):
    cylinder("Socle", w * 0.45, 0.05, (0, 0, 0.025), m("Gris_fonce", GRIS_FONCE), root, segments=12)
    cylinder("Tige", 0.022, h - 0.3, (0, 0, (h - 0.3) / 2), m("Or", OR, roughness=0.3, metallic=1.0), root, segments=8)
    _lamp_shade(root, w / 2, w * 0.3, 0.32, h - 0.16)


def lampSquareFloor(root, w, h, d):
    box("Socle", (w * 0.9, d * 0.9, 0.05), (0, 0, 0.025), m("Gris_fonce", GRIS_FONCE), root)
    cylinder("Tige", 0.022, h - 0.3, (0, 0, (h - 0.3) / 2), m("Gris_fonce", GRIS_FONCE), root, segments=8)
    box("Abat_jour", (w, d, 0.36), (0, 0, h - 0.18), m("Abat_jour", CREME, emission=1.2), root, bevel=0.02)


def lampSquareCeiling(root, w, h, d):
    cylinder("Fil", 0.01, h - 0.2, (0, 0, h - (h - 0.2) / 2), m("Gris_fonce", GRIS_FONCE), root, segments=6)
    box("Abat_jour", (w, d, 0.22), (0, 0, 0.11), m("Abat_jour", CREME, emission=2.0), root, bevel=0.02)


BOOK_COLORS = (ROUGE, BLEU_CANARD, MOUTARDE, VERT_SAPIN, BORDEAUX, CREME, BLEU_NUIT)


def bookcaseOpen(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    t = 0.05
    for side in (-1, 1):
        box("Cote", (t, d, h), (side * (w / 2 - t / 2), 0, h / 2), bois, root, bevel=0.01)
    box("Fond", (w, 0.03, h), (0, d / 2 - 0.015, h / 2), bois, root, bevel=0.0)
    shelves = 5
    rnd = random.Random(7)
    for i in range(shelves):
        z = 0.04 + i * (h - 0.08) / (shelves - 1)
        box("Etagere", (w - 2 * t, d - 0.03, 0.04), (0, -0.015, z), bois, root, bevel=0.008)
        if i == shelves - 1:
            continue
        x = -w / 2 + t + 0.01
        while x < w / 2 - t - 0.08:
            bw = rnd.uniform(0.045, 0.08)
            bh = rnd.uniform(0.22, 0.3)
            color = BOOK_COLORS[rnd.randrange(len(BOOK_COLORS))]
            box("Livre", (bw, d * 0.7, bh), (x + bw / 2, -0.02, z + 0.02 + bh / 2), m("Livre_%s" % str(color), color), root, bevel=0.006)
            x += bw + 0.006


def bookcaseClosedWide(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    box("Meuble", (w, d, h - 0.06), (0, 0, (h - 0.06) / 2), bois, root)
    box("Corniche", (w + 0.04, d + 0.04, 0.06), (0, 0, h - 0.03), bois, root)
    for i in range(4):
        x = -w / 2 + w / 8 + i * w / 4
        box("Porte", (w / 4 - 0.05, 0.03, h - 0.25), (x, -d / 2 - 0.01, (h - 0.06) / 2), m("Bois_clair", BOIS_CLAIR), root, bevel=0.012)
        ball("Bouton", 0.025, (x + (0.08 if i % 2 == 0 else -0.08), -d / 2 - 0.04, h * 0.5), m("Or", OR, roughness=0.3, metallic=1.0), root)


def pottedPlant(root, w, h, d):
    lathe("Pot", [(0.12, 0.0), (0.17, 0.04), (0.2, 0.36), (0.22, 0.4), (0.19, 0.42)], (0, 0, 0), m("Terre_cuite", TERRE_CUITE), root)
    cylinder("Terre", 0.18, 0.02, (0, 0, 0.39), m("Terre", BOIS_FONCE), root, segments=12, bevel=0)
    rnd = random.Random(3)
    for i in range(6):
        z = 0.55 + i * (h - 0.75) / 5
        r = 0.2 - i * 0.015
        color = VERT_SAPIN if i % 2 else VERT_FEUILLE
        ball("Feuillage", r, (rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), z), m("Feuille_%d" % (i % 2), color), root,
             scale=(1.0, 1.0, 0.8))
    cylinder("Tige", 0.02, h * 0.5, (0, 0, 0.4 + h * 0.25), m("Tige", VERT_SAPIN), root, segments=6)


KITCHEN = (0.47, 0.72, 0.64)  # Vert d'eau rétro


def _kitchen_body(root, w, h, d, doors=2):
    box("Plinthe", (w - 0.06, d - 0.08, 0.1), (0, 0.02, 0.05), m("Gris_fonce", GRIS_FONCE), root, bevel=0.01)
    box("Caisson", (w - 0.02, d - 0.04, h - 0.16), (0, 0.02, 0.1 + (h - 0.16) / 2), m("Cuisine", KITCHEN), root)
    box("Plan", (w, d, 0.06), (0, 0, h - 0.03), m("Plan_bois", BOIS_CLAIR), root, bevel=0.015)
    for i in range(doors):
        x = -w / 2 + w / (2 * doors) + i * w / doors
        box("Porte", (w / doors - 0.05, 0.03, h - 0.28), (x, -d / 2 + 0.01, 0.12 + (h - 0.28) / 2 + 0.02),
            m("Cuisine_porte", (0.55, 0.80, 0.72)), root, bevel=0.012)
        box("Poignee", (0.12, 0.03, 0.025), (x, -d / 2 - 0.02, h - 0.24), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.008)


def kitchenCabinet(root, w, h, d):
    _kitchen_body(root, w, h, d)


def kitchenSink(root, w, h, d):
    top = h - 0.09  # le robinet dépasse du plan de travail
    _kitchen_body(root, w, top, d)
    inox = m("Inox", INOX, roughness=0.3, metallic=1.0)
    box("Evier", (w * 0.6, d * 0.55, 0.02), (0, -0.05, top + 0.002), m("Evier", GRIS_FONCE, roughness=0.4, metallic=0.6), root, bevel=0.01)
    cylinder("Robinet", 0.025, 0.09, (0, d * 0.32, top + 0.045), inox, root, segments=8)
    box("Bec", (0.04, 0.16, 0.03), (0, d * 0.25, h - 0.015), inox, root, bevel=0.01)


def kitchenStove(root, w, h, d):
    blanc = m("Email_blanc", BLANC, roughness=0.4)
    box("Plinthe", (w - 0.06, d - 0.08, 0.1), (0, 0.02, 0.05), m("Gris_fonce", GRIS_FONCE), root, bevel=0.01)
    box("Corps", (w - 0.02, d - 0.04, h - 0.1), (0, 0.02, 0.1 + (h - 0.1) / 2), blanc, root)
    box("Porte_four", (w * 0.8, 0.03, h * 0.5), (0, -d / 2 + 0.01, 0.15 + h * 0.25), blanc, root, bevel=0.015)
    box("Vitre_four", (w * 0.55, 0.02, h * 0.25), (0, -d / 2 - 0.01, 0.17 + h * 0.25), m("Vitre_noire", NOIR, roughness=0.2), root, bevel=0.01)
    box("Poignee", (w * 0.6, 0.04, 0.03), (0, -d / 2 - 0.03, 0.15 + h * 0.5 - 0.03), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.01)
    for i in range(4):
        cylinder("Bouton", 0.025, 0.03, (-w * 0.3 + i * w * 0.2, -d / 2 - 0.01, h - 0.1), m("Noir", NOIR), root,
                 segments=8, rotation=(R(90), 0, 0))
    for x in (-1, 1):
        for y in (-1, 1):
            cylinder("Feu", 0.11 if y > 0 else 0.08, 0.02, (x * w * 0.22, y * d * 0.2, h + 0.0), m("Noir", NOIR), root, segments=12)


def kitchenFridgeLarge(root, w, h, d):
    blanc = m("Email_creme", (0.95, 0.92, 0.82), roughness=0.35)
    box("Frigo", (w, d - 0.04, h), (0, 0.02, h / 2), blanc, root, bevel=0.08)
    box("Joint", (0.015, 0.02, h - 0.2), (0, -d / 2 - 0.0, h / 2), m("Gris_fonce", GRIS_FONCE), root, bevel=0)
    inox = m("Inox", INOX, roughness=0.3, metallic=1.0)
    for side in (-1, 1):
        box("Poignee", (0.04, 0.05, h * 0.45), (side * 0.07, -d / 2 - 0.03, h * 0.6), inox, root, bevel=0.015)
    for i, color in enumerate((ROUGE, MOUTARDE, BLEU_CANARD)):
        box("Aimant", (0.06, 0.02, 0.06), (w * 0.25 + (i - 1) * 0.1, -d / 2 - 0.005, h * 0.78 + (i % 2) * 0.08),
            m("Aimant_%d" % i, color), root, bevel=0.01)
    box("Dessin", (0.22, 0.01, 0.28), (-w * 0.25, -d / 2 - 0.005, h * 0.72), m("Papier", BLANC), root, bevel=0)
    ball("Soleil_dessin", 0.05, (-w * 0.25, -d / 2 - 0.012, h * 0.78), m("Feutre_jaune", JAUNE), root, scale=(1, 0.2, 1))


def loungeSofa(root, w, h, d):
    velours = m("Velours", BLEU_CANARD, roughness=0.9)
    coussin = m("Velours_clair", (0.12, 0.47, 0.55), roughness=0.9)
    arm = 0.22
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.06, 0.06, 0.1), (x * (w / 2 - 0.1), y * (d / 2 - 0.1), 0.05), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    box("Base", (w, d, 0.3), (0, 0, 0.25), velours, root, bevel=0.06)
    box("Dossier", (w, 0.24, h - 0.1), (0, d / 2 - 0.12, 0.1 + (h - 0.1) / 2), velours, root, bevel=0.09)
    for side in (-1, 1):
        box("Accoudoir", (arm, d, 0.62), (side * (w / 2 - arm / 2), 0, 0.41), velours, root, bevel=0.08)
    seat_w = (w - 2 * arm) / 3
    for i in range(3):
        x = -w / 2 + arm + seat_w / 2 + i * seat_w
        box("Coussin", (seat_w - 0.02, d - 0.3, 0.16), (x, -0.1, 0.47), coussin, root, bevel=0.06)
    for side in (-1, 1):
        box("Petit_coussin", (0.36, 0.14, 0.32), (side * (w / 2 - arm - 0.25), d / 2 - 0.3, 0.68), m("Coussin_moutarde", MOUTARDE), root,
            bevel=0.06, rotation=(R(-12), 0, R(side * 8)))


def cabinetTelevision(root, w, h, d):
    bois = m("Bois_clair", BOIS_CLAIR)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.05, 0.05, 0.12), (x * (w / 2 - 0.08), y * (d / 2 - 0.08), 0.06), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    box("Meuble", (w, d, h - 0.12), (0, 0, 0.12 + (h - 0.12) / 2), bois, root)
    for side in (-1, 1):
        box("Porte", (w * 0.3, 0.03, h - 0.24), (side * w * 0.32, -d / 2 - 0.0, 0.12 + (h - 0.12) / 2), m("Bois_fonce", BOIS_FONCE), root, bevel=0.012)
    box("Niche", (w * 0.3, 0.02, h - 0.3), (0, -d / 2 + 0.02, 0.12 + (h - 0.12) / 2), m("Gris_fonce", GRIS_FONCE), root, bevel=0)


def coatRackStanding(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    for a in (0, 90):
        box("Pied", (w * 0.9, 0.06, 0.05), (0, 0, 0.025), bois, root, rotation=(0, 0, R(a)))
    cylinder("Mat", 0.03, h - 0.05, (0, 0, (h - 0.05) / 2), bois, root, segments=8)
    for i in range(4):
        a = R(45 + 90 * i)
        box("Patere", (0.03, 0.18, 0.03), (math.sin(a) * 0.07, math.cos(a) * 0.07, h - 0.15), bois, root,
            rotation=(R(-35), 0, -a))
    # Un imperméable jaune et un chapeau : la panoplie du braqueur discret.
    box("Imper", (0.36, 0.14, 0.75), (0, -0.12, h - 0.62), m("Imper_jaune", JAUNE), root, bevel=0.05)
    cylinder("Chapeau", 0.09, 0.1, (0.0, 0.0, h - 0.02), m("Noir", NOIR), root, segments=10)
    cylinder("Bord", 0.15, 0.015, (0.0, 0.0, h - 0.07), m("Noir", NOIR), root, segments=10)


def bedDouble(root, w, h, d):
    """Le grand lit du notaire, tête de lit contre le mur (+Y)."""
    bois = m("Bois_fonce", BOIS_FONCE)
    box("Cadre", (w, d, 0.3), (0, 0, 0.25), bois, root, bevel=0.03)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.08, 0.08, 0.12), (x * (w / 2 - 0.08), y * (d / 2 - 0.08), 0.06), bois, root, bevel=0.01)
    box("Matelas", (w - 0.08, d - 0.12, 0.2), (0, -0.04, 0.5), m("Drap", CREME), root, bevel=0.06)
    box("Couette", (w - 0.04, d * 0.62, 0.12), (0, -d * 0.2, 0.62), m("Couette", BORDEAUX), root, bevel=0.05)
    box("Repli", (w - 0.02, 0.18, 0.13), (0, d * 0.1, 0.63), m("Drap", CREME), root, bevel=0.05)
    for side in (-1, 1):
        box("Oreiller", (w * 0.38, 0.32, 0.12), (side * w * 0.22, d / 2 - 0.3, 0.66), m("Oreiller", BLANC), root, bevel=0.05)
    box("Tete_de_lit", (w + 0.06, 0.1, h), (0, d / 2 - 0.05, h / 2), bois, root, bevel=0.03)
    box("Capitonnage", (w * 0.85, 0.04, h * 0.45), (0, d / 2 - 0.11, h * 0.7), m("Velours_lit", BLEU_CANARD, roughness=0.9), root, bevel=0.02)


def nightstand(root, w, h, d):
    bois = m("Bois_clair", BOIS_CLAIR)
    box("Meuble", (w, d, h - 0.08), (0, 0, 0.08 + (h - 0.08) / 2), bois, root)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.04, 0.04, 0.08), (x * (w / 2 - 0.05), y * (d / 2 - 0.05), 0.04), m("Bois_fonce", BOIS_FONCE), root, bevel=0.005)
    box("Tiroir", (w * 0.85, 0.02, h * 0.3), (0, -d / 2 - 0.005, h * 0.65), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    ball("Bouton", 0.02, (0, -d / 2 - 0.03, h * 0.65), m("Or", OR, roughness=0.3, metallic=1.0), root)


def wardrobe(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    box("Armoire", (w, d, h - 0.05), (0, 0, (h - 0.05) / 2), bois, root, bevel=0.02)
    box("Corniche", (w + 0.06, d + 0.04, 0.06), (0, 0, h - 0.03), bois, root, bevel=0.015)
    for side in (-1, 1):
        box("Porte", (w / 2 - 0.06, 0.03, h - 0.3), (side * w / 4, -d / 2 - 0.005, h / 2), m("Bois_clair", BOIS_CLAIR), root, bevel=0.015)
        box("Miroir", (w / 2 - 0.2, 0.01, h * 0.5), (side * w / 4, -d / 2 - 0.02, h * 0.55), m("Miroir", BLEU_CIEL, roughness=0.05, metallic=0.6), root, bevel=0)
        box("Poignee", (0.03, 0.03, 0.18), (side * 0.06, -d / 2 - 0.035, h * 0.5), m("Or", OR, roughness=0.3, metallic=1.0), root, bevel=0.008)


def dresser(root, w, h, d):
    bois = m("Bois_clair", BOIS_CLAIR)
    box("Commode", (w, d, h - 0.1), (0, 0, 0.1 + (h - 0.1) / 2), bois, root, bevel=0.02)
    box("Dessus", (w + 0.04, d + 0.03, 0.04), (0, 0, h - 0.02), m("Bois_fonce", BOIS_FONCE), root, bevel=0.012)
    for x in (-1, 1):
        box("Pied", (0.06, d - 0.06, 0.1), (x * (w / 2 - 0.06), 0, 0.05), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    for i in range(3):
        z = 0.2 + i * (h - 0.3) / 3
        box("Tiroir", (w - 0.1, 0.02, (h - 0.3) / 3 - 0.04), (0, -d / 2 - 0.005, z + (h - 0.3) / 6), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
        for side in (-1, 1):
            ball("Bouton", 0.02, (side * w * 0.25, -d / 2 - 0.03, z + (h - 0.3) / 6), m("Or", OR, roughness=0.3, metallic=1.0), root)


def armchair(root, w, h, d):
    cuir = m("Cuir_fauteuil", (0.55, 0.28, 0.12), roughness=0.55)
    box("Assise", (w, d, 0.42), (0, 0, 0.21 + 0.05), cuir, root, bevel=0.08)
    box("Dossier", (w, 0.22, h), (0, d / 2 - 0.11, h / 2), cuir, root, bevel=0.1)
    for side in (-1, 1):
        box("Accoudoir", (0.18, d, 0.66), (side * (w / 2 - 0.09), 0, 0.33), cuir, root, bevel=0.08)
    box("Coussin", (w - 0.38, d - 0.3, 0.12), (0, -0.08, 0.52), m("Coussin_moutarde", MOUTARDE), root, bevel=0.05)


def poolTable(root, w, h, d):
    bois = m("Bois_fonce", BOIS_FONCE)
    tapis = m("Tapis_billard", (0.08, 0.45, 0.22), roughness=0.95)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.14, 0.14, h - 0.15), (x * (w / 2 - 0.15), y * (d / 2 - 0.15), (h - 0.15) / 2), bois, root, bevel=0.03)
    box("Caisse", (w, d, 0.2), (0, 0, h - 0.1), bois, root, bevel=0.04)
    box("Tapis", (w - 0.2, d - 0.2, 0.02), (0, 0, h + 0.005), tapis, root, bevel=0)
    rnd = random.Random(9)
    colors = (ROUGE, JAUNE, BLEU_CANARD, VERT_SAPIN, BORDEAUX, NOIR, BLANC)
    for i, color in enumerate(colors):
        ball("Bille", 0.03, (rnd.uniform(-w * 0.35, w * 0.35), rnd.uniform(-d * 0.3, d * 0.3), h + 0.04), m("Bille_%d" % i, color, roughness=0.2), root)
    box("Queue", (w * 0.6, 0.025, 0.025), (0, -d * 0.2, h + 0.03), m("Bois_clair", BOIS_CLAIR), root, bevel=0.005, rotation=(0, 0, R(12)))


def pedestal(root, w, h, d):
    marbre = m("Marbre", (0.90, 0.88, 0.84), roughness=0.3)
    box("Base", (w, d, 0.12), (0, 0, 0.06), marbre, root, bevel=0.02)
    box("Colonne", (w * 0.7, d * 0.7, h - 0.24), (0, 0, 0.12 + (h - 0.24) / 2), marbre, root, bevel=0.02)
    box("Dessus", (w, d, 0.12), (0, 0, h - 0.06), marbre, root, bevel=0.02)


# =====================================================================================
#  La planque (le garage de la bande)
# =====================================================================================

def contractBoard(root, w, h, d):
    """Le tableau des contrats : liège, photos de repérage, plans, et ficelles rouges."""
    box("Cadre", (w, d, h), (0, 0, h / 2), m("Bois_fonce", BOIS_FONCE), root, bevel=0.02)
    box("Liege", (w - 0.08, 0.02, h - 0.08), (0, -d / 2 - 0.005, h / 2), m("Liege", (0.72, 0.52, 0.30), roughness=1.0), root, bevel=0)
    rnd = random.Random(21)
    pins = []
    face = -d / 2 - 0.02
    papers = [(-0.5, 0.75, 0.32, 0.24, BLANC), (0.05, 0.8, 0.28, 0.2, CREME), (0.55, 0.7, 0.3, 0.26, BLANC),
              (-0.45, 0.35, 0.36, 0.26, BLEU_CIEL), (0.15, 0.32, 0.3, 0.22, CREME), (0.6, 0.28, 0.24, 0.3, BLANC)]
    for i, (x, z, pw, ph, color) in enumerate(papers):
        x *= w / 1.6
        z *= h
        tilt = rnd.uniform(-8, 8)
        box("Papier", (pw, 0.006, ph), (x, face, z), m("Papier_%d" % i, color), root, bevel=0, rotation=(0, R(tilt), 0))
        # Une « photo » : un petit carré de couleur sombre sur certains papiers.
        if i % 2 == 0:
            box("Photo", (pw * 0.6, 0.004, ph * 0.55), (x, face - 0.005, z + ph * 0.08), m("Photo_%d" % i, (0.25, 0.32, 0.42)), root,
                bevel=0, rotation=(0, R(tilt), 0))
        pin = (x, face - 0.012, z + ph * 0.4)
        ball("Punaise", 0.015, pin, m("Punaise", ROUGE), root)
        pins.append(pin)
    # Les ficelles rouges qui relient les indices.
    for a_, b_ in ((0, 4), (2, 4), (3, 1), (5, 1)):
        x0, y0, z0 = pins[a_]
        x1, y1, z1 = pins[b_]
        length = math.hypot(x1 - x0, z1 - z0)
        angle = math.atan2(z1 - z0, x1 - x0)
        box("Ficelle", (length, 0.004, 0.008), ((x0 + x1) / 2, y0 - 0.004, (z0 + z1) / 2), m("Ficelle", ROUGE), root, bevel=0,
            rotation=(0, -angle, 0))


def workbench(root, w, h, d):
    """L'établi : plan de travail, étau, outils accrochés."""
    bois = m("Bois_clair", BOIS_CLAIR)
    metal = m("Metal_peint", (0.20, 0.30, 0.45), roughness=0.5, metallic=0.4)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Pied", (0.07, 0.07, h - 0.06), (x * (w / 2 - 0.06), y * (d / 2 - 0.06), (h - 0.06) / 2), metal, root, bevel=0.01)
    box("Etagere_basse", (w - 0.1, d - 0.1, 0.03), (0, 0, 0.2), bois, root, bevel=0.005)
    box("Plan", (w, d, 0.06), (0, 0, h - 0.03), bois, root, bevel=0.015)
    box("Panneau", (w, 0.03, 0.9), (0, d / 2 - 0.015, h + 0.45), m("Panneau_perfore", (0.55, 0.45, 0.32)), root, bevel=0.005)
    box("Etau", (0.16, 0.18, 0.12), (w * 0.35, -d * 0.25, h + 0.06), metal, root, bevel=0.02)
    box("Marteau_manche", (0.03, 0.03, 0.3), (-w * 0.3, d / 2 - 0.05, h + 0.5), m("Bois_fonce", BOIS_FONCE), root, bevel=0.005)
    box("Marteau_tete", (0.12, 0.04, 0.04), (-w * 0.3, d / 2 - 0.05, h + 0.66), m("Acier", GRIS_FONCE, metallic=0.8), root, bevel=0.008)
    box("Cle", (0.04, 0.02, 0.26), (-w * 0.15, d / 2 - 0.04, h + 0.55), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.005)
    box("Tournevis", (0.025, 0.025, 0.22), (0.0, d / 2 - 0.04, h + 0.5), m("Manche_jaune", JAUNE), root, bevel=0.005)
    box("Boite", (0.4, 0.22, 0.18), (w * 0.05, -d * 0.1, h + 0.09), m("Boite_rouge", ROUGE, roughness=0.5), root, bevel=0.02)


def shelf(root, w, h, d):
    """Une étagère métallique à quatre plateaux."""
    metal = m("Metal_gris", GRIS, roughness=0.5, metallic=0.5)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Montant", (0.04, 0.04, h), (x * (w / 2 - 0.02), y * (d / 2 - 0.02), h / 2), metal, root, bevel=0.005)
    for i in range(4):
        box("Plateau", (w, d, 0.03), (0, 0, 0.12 + i * (h - 0.2) / 3), metal, root, bevel=0.005)


def trophy(root, w, h, d):
    """Une coupe dorée pour le mur des trophées."""
    gold = m("Or", OR, roughness=0.3, metallic=1.0)
    box("Socle", (w * 0.7, d * 0.7, h * 0.15), (0, 0, h * 0.075), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    cylinder("Pied", w * 0.08, h * 0.3, (0, 0, h * 0.3), gold, root, segments=8)
    lathe("Coupe", [(w * 0.1, h * 0.45), (w * 0.35, h * 0.6), (w * 0.45, h * 0.85), (w * 0.48, h)], (0, 0, 0), gold, root)
    text("Dollar", "$", h * 0.25, (0, -w * 0.4, h * 0.72), m("Noir", NOIR), root, extrude=0.004)


def eqShoes(root, w, h, d):
    """Équipement : une paire de baskets silencieuses."""
    for side in (-1, 1):
        x = side * w * 0.24
        box("Semelle", (w * 0.42, d, h * 0.25), (x, 0, h * 0.125), m("Semelle", BLANC), root, bevel=0.015)
        box("Dessus", (w * 0.4, d * 0.75, h * 0.6), (x, d * 0.1, h * 0.5), m("Toile", NOIR), root, bevel=0.03)
        box("Bande", (w * 0.41, d * 0.3, h * 0.12), (x, d * 0.15, h * 0.55), m("Bande_jaune", JAUNE), root, bevel=0.01)


def eqCutters(root, w, h, d):
    """Équipement : une grosse pince coupante."""
    for side in (-1, 1):
        box("Manche", (0.04, d * 0.7, 0.04), (side * w * 0.12, d * 0.1, h * 0.5), m("Manche_rouge", ROUGE), root, bevel=0.01,
            rotation=(0, 0, R(side * 6)))
    box("Machoire", (w * 0.35, d * 0.22, h * 0.6), (0, -d * 0.38, h * 0.5), m("Acier", GRIS_FONCE, metallic=0.8), root, bevel=0.01)


def eqStraps(root, w, h, d):
    """Équipement : un rouleau de sangles jaunes et sa boucle."""
    cylinder("Rouleau", w * 0.45, h * 0.5, (0, 0, h * 0.25), m("Sangle", JAUNE, roughness=0.8), root, segments=14)
    cylinder("Centre", w * 0.15, h * 0.52, (0, 0, h * 0.25), m("Noir", NOIR), root, segments=10)
    box("Boucle", (w * 0.3, d * 0.2, h * 0.35), (w * 0.4, 0, h * 0.4), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.01)


def eqDolly(root, w, h, d):
    """Équipement : un diable pour traîner le lourd."""
    metal = m("Metal_rouge", ROUGE, roughness=0.5, metallic=0.3)
    for side in (-1, 1):
        box("Montant", (0.04, 0.04, h), (side * w * 0.35, d * 0.1, h / 2), metal, root, bevel=0.01, rotation=(R(-8), 0, 0))
        cylinder("Roue", h * 0.12, 0.05, (side * w * 0.42, d * 0.15, h * 0.12), m("Noir", NOIR), root, segments=12, rotation=(0, R(90), 0))
    box("Pelle", (w * 0.8, d * 0.5, 0.03), (0, -d * 0.2, 0.03), metal, root, bevel=0.01)
    box("Poignee", (w * 0.8, 0.04, 0.04), (0, d * 0.25, h - 0.02), metal, root, bevel=0.01)


def eqJammer(root, w, h, d):
    """Le brouilleur de caméras : un boîtier noir, trois antennes, des voyants."""
    noir = m("Boitier_noir", GRIS_FONCE, roughness=0.5)
    box("Boitier", (w, d, h * 0.45), (0, 0, h * 0.225), noir, root, bevel=0.02)
    for i, x in enumerate((-0.3, 0.0, 0.3)):
        cylinder("Antenne", 0.012, h * 0.55, (x * w, d * 0.2, h * 0.45 + h * 0.27), m("Noir", NOIR), root, segments=6,
                 rotation=(0, R((i - 1) * 12), 0))
        ball("Bout", 0.022, (x * w + (i - 1) * 0.05, d * 0.2, h * 0.99), m("Noir", NOIR), root)
    for i, color in enumerate((ROUGE, MOUTARDE, VERT_CLAIR)):
        box("Voyant", (0.03, 0.01, 0.03), (-w * 0.3 + i * 0.06, -d / 2 - 0.004, h * 0.3), m("Voyant_" + str(i), color, emission=3.0), root, bevel=0)
    box("Ecran", (w * 0.35, 0.01, h * 0.15), (w * 0.2, -d / 2 - 0.004, h * 0.26), m("Ecran_vert", (0.2, 0.8, 0.4), emission=1.5), root, bevel=0)


def eqSuction(root, w, h, d):
    """Les ventouses de vitrier : deux coupelles reliées par une poignée."""
    gris = m("Ventouse", (0.25, 0.25, 0.28), roughness=0.4)
    jaune = m("Poignee_jaune", JAUNE, roughness=0.5)
    for x in (-1, 1):
        cylinder("Coupelle", w * 0.22, h * 0.25, (x * w * 0.27, 0, h * 0.125), gris, root, segments=14, radius_top=w * 0.12)
        cylinder("Pied", 0.025, h * 0.45, (x * w * 0.27, 0, h * 0.45), jaune, root, segments=6)
    box("Poignee", (w * 0.7, 0.06, 0.05), (0, 0, h * 0.72), jaune, root, bevel=0.02)


def eqKeys(root, w, h, d):
    """Équipement : les clés de la grande camionnette, avec un gros porte-clés « XL »."""
    box("Porte_cle", (w * 0.6, d * 0.3, h * 0.6), (0, 0, h * 0.4), m("Porte_cle", JAUNE), root, bevel=0.02)
    text("XL", "XL", h * 0.35, (0, -d * 0.16, h * 0.42), m("Noir", NOIR), root, extrude=0.004)
    for i in range(2):
        box("Cle", (w * 0.12, 0.01, h * 0.45), (w * (0.2 + i * 0.1), 0, h * 0.85), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.003,
            rotation=(0, R(15 + i * 15), 0))


# =====================================================================================
#  La bijouterie
# =====================================================================================

def displayCase(root, w, h, d):
    """Le meuble d'une vitrine à bijoux (la vitre du dessus est ajoutée par Godot : on la brise)."""
    bois = m("Bois_fonce", BOIS_FONCE)
    box("Meuble", (w, d, h - 0.05), (0, 0, (h - 0.05) / 2), bois, root, bevel=0.02)
    box("Velours", (w - 0.08, d - 0.08, 0.02), (0, 0, h - 0.04), m("Velours_bleu", BLEU_NUIT, roughness=1.0), root, bevel=0)
    box("Liseré", (w + 0.01, d + 0.01, 0.04), (0, 0, h - 0.1), m("Or", OR, roughness=0.3, metallic=1.0), root, bevel=0.005)
    box("Plinthe", (w - 0.04, d - 0.04, 0.08), (0, 0, 0.04), m("Noir", NOIR), root, bevel=0.01)


def counter(root, w, h, d):
    """Le comptoir de la bijouterie."""
    box("Comptoir", (w, d, h - 0.05), (0, 0, (h - 0.05) / 2), m("Bois_clair", BOIS_CLAIR), root, bevel=0.02)
    box("Dessus", (w + 0.04, d + 0.04, 0.05), (0, 0, h - 0.025), m("Marbre_noir", GRIS_FONCE, roughness=0.3), root, bevel=0.01)
    box("Bandeau", (w * 0.9, 0.02, h * 0.25), (0, -d / 2 - 0.005, h * 0.6), m("Or", OR, roughness=0.3, metallic=1.0), root, bevel=0.005)


def cashRegister(root, w, h, d):
    """Une vieille caisse enregistreuse (décor : la liasse de billets est posée à côté)."""
    metal = m("Caisse_metal", (0.55, 0.12, 0.10), roughness=0.4, metallic=0.4)
    box("Corps", (w, d, h * 0.55), (0, 0, h * 0.275), metal, root, bevel=0.02)
    box("Clavier", (w * 0.8, d * 0.4, h * 0.15), (0, -d * 0.2, h * 0.6), m("Touches", CREME), root, bevel=0.01, rotation=(R(-20), 0, 0))
    box("Afficheur", (w * 0.5, d * 0.2, h * 0.3), (0, d * 0.25, h * 0.8), metal, root, bevel=0.015)
    box("Chiffres", (w * 0.4, 0.01, h * 0.1), (0, d * 0.14, h * 0.85), m("Afficheur", (0.3, 1.0, 0.4), emission=1.5), root, bevel=0)


def grandfatherClock(root, w, h, d):
    """L'horloge de collection (butin lourd et fragile)."""
    bois = m("Bois_fonce", BOIS_FONCE)
    box("Caisse", (w, d, h * 0.75), (0, 0, h * 0.375), bois, root, bevel=0.03)
    box("Tete", (w * 1.1, d * 1.1, h * 0.25), (0, 0, h * 0.875), bois, root, bevel=0.04)
    cylinder("Cadran", w * 0.38, 0.02, (0, -d * 0.56, h * 0.87), m("Cadran", CREME, roughness=0.3), root, segments=16, rotation=(R(90), 0, 0))
    box("Aiguille", (0.02, 0.01, w * 0.3), (0, -d * 0.58, h * 0.9), m("Noir", NOIR), root, bevel=0)
    box("Vitre", (w * 0.6, 0.01, h * 0.45), (0, -d / 2 - 0.005, h * 0.4), m("Vitre_horloge", (0.6, 0.7, 0.8), roughness=0.1, metallic=0.3), root, bevel=0)
    cylinder("Balancier", w * 0.12, 0.02, (0, -d * 0.4, h * 0.25), m("Or", OR, roughness=0.3, metallic=1.0), root, segments=12, rotation=(R(90), 0, 0))
    box("Tige", (0.02, 0.01, h * 0.25), (0, -d * 0.4, h * 0.38), m("Or", OR, roughness=0.3, metallic=1.0), root, bevel=0)


def ring(root, w, h, d):
    """Une bague en diamant dans son écrin."""
    box("Ecrin", (w, d, h * 0.5), (0, 0, h * 0.25), m("Velours_rouge", BORDEAUX, roughness=0.9), root, bevel=0.01)
    lathe("Anneau", [(w * 0.18, h * 0.5), (w * 0.22, h * 0.6), (w * 0.22, h * 0.75), (w * 0.18, h * 0.85)], (0, 0, 0),
          m("Or", OR, roughness=0.3, metallic=1.0), root, segments=12)
    ball("Diamant", w * 0.13, (0, 0, h * 0.92), m("Diamant", (0.85, 0.95, 1.0), roughness=0.05, emission=0.6), root)


# =====================================================================================
#  Le musée
# =====================================================================================

def securityCamera(root, w, h, d):
    """Une caméra de surveillance (Godot la fait pivoter) : face avant vers -Y."""
    blanc = m("Plastique_blanc", BLANC, roughness=0.4)
    box("Corps", (w * 0.6, d * 0.8, h * 0.6), (0, -d * 0.05, h * 0.5), blanc, root, bevel=0.03)
    box("Visiere", (w * 0.7, d * 0.4, 0.02), (0, -d * 0.25, h * 0.82), blanc, root, bevel=0.005)
    cylinder("Objectif", w * 0.17, 0.06, (0, -d * 0.48, h * 0.5), m("Objectif", NOIR, roughness=0.1), root, segments=12,
             rotation=(R(90), 0, 0))
    ball("Voyant", 0.02, (w * 0.2, -d * 0.46, h * 0.68), m("Voyant_rouge", ROUGE, emission=4.0), root)
    box("Support", (0.05, d * 0.3, 0.05), (0, d * 0.4, h * 0.5), m("Gris_fonce", GRIS_FONCE), root, bevel=0.01)


def securityConsole(root, w, h, d):
    """Le pupitre de la salle de sécurité, avec ses écrans de surveillance."""
    metal = m("Metal_gris", GRIS_FONCE, roughness=0.5, metallic=0.4)
    box("Pupitre", (w, d, h * 0.45), (0, 0, h * 0.225), metal, root, bevel=0.02)
    box("Clavier", (w * 0.6, d * 0.4, 0.03), (0, -d * 0.15, h * 0.46), m("Clavier", NOIR), root, bevel=0.005, rotation=(R(-10), 0, 0))
    box("Gros_bouton", (0.1, 0.1, 0.04), (w * 0.38, -d * 0.2, h * 0.47), m("Bouton_rouge", ROUGE, emission=1.0), root, bevel=0.01)
    for i in range(3):
        for j in range(2):
            x = (i - 1) * w * 0.32
            z = h * 0.62 + j * h * 0.2
            box("Ecran", (w * 0.3, 0.06, h * 0.18), (x, d * 0.3, z), m("Ecran_bord", NOIR), root, bevel=0.01)
            box("Image", (w * 0.26, 0.01, h * 0.14), (x, d * 0.3 - 0.035, z), m("Image_%d" % ((i + j) % 3), [(0.2, 0.5, 0.35), (0.25, 0.35, 0.6), (0.45, 0.45, 0.5)][(i + j) % 3], emission=1.5), root, bevel=0)


def crown(root, w, h, d):
    """La couronne du trésor royal."""
    gold = m("Or", OR, roughness=0.25, metallic=1.0)
    lathe("Bandeau", [(w * 0.42, 0), (w * 0.45, h * 0.1), (w * 0.45, h * 0.45), (w * 0.42, h * 0.5)], (0, 0, 0), gold, root, segments=16)
    for i in range(8):
        a = 2 * math.pi * i / 8
        cylinder("Pointe", w * 0.05, h * 0.45, (math.cos(a) * w * 0.43, math.sin(a) * d * 0.43, h * 0.7), gold, root, segments=6, radius_top=0.003)
        ball("Perle", w * 0.04, (math.cos(a) * w * 0.43, math.sin(a) * d * 0.43, h * 0.95), m("Perle", BLANC, roughness=0.2), root)
    for i, color in enumerate((ROUGE, BLEU_CIEL, VERT_FEUILLE, ROUGE)):
        a = 2 * math.pi * i / 4
        ball("Gemme", w * 0.06, (math.cos(a) * w * 0.46, math.sin(a) * d * 0.46, h * 0.25), m("Gemme_%d" % i, color, roughness=0.05, emission=0.6), root)


def goldMask(root, w, h, d):
    """Un masque funéraire doré (sur son petit support)."""
    gold = m("Or", OR, roughness=0.25, metallic=1.0)
    box("Support", (w * 0.5, d, h * 0.12), (0, 0, h * 0.06), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    box("Visage", (w * 0.8, d * 0.5, h * 0.7), (0, 0, h * 0.5), gold, root, bevel=0.06)
    for side in (-1, 1):
        box("Oeil", (w * 0.18, 0.02, h * 0.08), (side * w * 0.18, -d * 0.26, h * 0.6), m("Lapis", BLEU_NUIT), root, bevel=0.005)
    box("Nez", (w * 0.1, d * 0.12, h * 0.15), (0, -d * 0.3, h * 0.48), gold, root, bevel=0.02)
    box("Coiffe", (w, d * 0.5, h * 0.25), (0, d * 0.05, h * 0.82), m("Coiffe", BLEU_CANARD, roughness=0.4), root, bevel=0.05)


def fossilEgg(root, w, h, d):
    """Un œuf de dinosaure fossilisé, sur son présentoir."""
    box("Presentoir", (w, d, h * 0.15), (0, 0, h * 0.075), m("Bois_fonce", BOIS_FONCE), root, bevel=0.02)
    ball("Oeuf", w * 0.42, (0, 0, h * 0.55), m("Fossile", (0.62, 0.55, 0.45), roughness=0.95), root, subdivisions=2, scale=(1, 1, 1.25))


def museumBench(root, w, h, d):
    """Un banc de musée."""
    box("Assise", (w, d, 0.08), (0, 0, h - 0.04), m("Cuir_noir", GRIS_FONCE, roughness=0.6), root, bevel=0.03)
    for x in (-1, 1):
        box("Pied", (0.06, d * 0.8, h - 0.08), (x * (w / 2 - 0.15), 0, (h - 0.08) / 2), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.01)


def ropePost(root, w, h, d):
    """Un poteau de cordon (pour tenir les visiteurs à distance des œuvres)."""
    gold = m("Or", OR, roughness=0.3, metallic=1.0)
    cylinder("Socle", w * 0.5, 0.04, (0, 0, 0.02), gold, root, segments=12)
    cylinder("Poteau", w * 0.12, h - 0.06, (0, 0, (h - 0.06) / 2), gold, root, segments=8)
    ball("Boule", w * 0.2, (0, 0, h - 0.04), gold, root)


# =====================================================================================
#  Jardin
# =====================================================================================

def _trunk(root, h, radius):
    cylinder("Tronc", radius, h, (0, 0, h / 2), m("Ecorce", BOIS_FONCE), root, segments=8, radius_top=radius * 0.7)


def tree_default(root, w, h, d):
    _trunk(root, h * 0.45, 0.28)
    for i, (z, s) in enumerate(((0.45, 0.42), (0.65, 0.36), (0.83, 0.26))):
        ball("Feuillage", w * s, (0, 0, h * z + w * 0.05), m("Feuille_%d" % (i % 2), VERT_FEUILLE if i % 2 else VERT_SAPIN), root,
             scale=(1.0, d / w, 0.85))


def tree_detailed(root, w, h, d):
    _trunk(root, h * 0.25, 0.25)
    for i in range(3):
        base = h * (0.2 + i * 0.24)
        radius = w * (0.5 - i * 0.12)
        cylinder("Etage", radius, h * 0.34, (0, 0, base + h * 0.17), m("Sapin_%d" % (i % 2), VERT_SAPIN if i % 2 == 0 else (0.12, 0.48, 0.30)),
                 root, segments=8, radius_top=0.05)


def tree_fat(root, w, h, d):
    _trunk(root, h * 0.4, 0.32)
    ball("Feuillage", w * 0.5, (0, 0, h * 0.62), m("Feuille_0", VERT_FEUILLE), root, subdivisions=1, scale=(1.0, d / w, 0.78))


def tree_oak(root, w, h, d):
    _trunk(root, h * 0.5, 0.3)
    rnd = random.Random(11)
    for i in range(5):
        a = 2 * math.pi * i / 5
        ball("Feuillage", w * 0.3, (math.sin(a) * w * 0.2, math.cos(a) * d * 0.2, h * 0.62 + rnd.uniform(-0.3, 0.4)),
             m("Feuille_%d" % (i % 2), VERT_FEUILLE if i % 2 else VERT_SAPIN), root, scale=(1, 1, 0.85))
    ball("Cime", w * 0.32, (0, 0, h * 0.8), m("Feuille_clair", VERT_CLAIR), root, scale=(1, 1, 0.8))


def plant_bushDetailed(root, w, h, d):
    rnd = random.Random(5)
    for i in range(6):
        a = 2 * math.pi * i / 6
        ball("Buisson", w * 0.26, (math.sin(a) * w * 0.22, math.cos(a) * d * 0.22, h * 0.42 + rnd.uniform(-0.05, 0.08)),
             m("Feuille_%d" % (i % 2), VERT_FEUILLE if i % 2 else VERT_SAPIN), root, scale=(1, 1, 0.8))
    ball("Dessus", w * 0.3, (0, 0, h * 0.62), m("Feuille_clair", VERT_CLAIR), root, scale=(1, 1, 0.7))


def _flower(root, w, h, d, color):
    cylinder("Tige", 0.012, h * 0.8, (0, 0, h * 0.4), m("Tige", VERT_SAPIN), root, segments=6)
    for side in (-1, 1):
        ball("Feuille", 0.05, (side * 0.05, 0, h * 0.35), m("Feuille_0", VERT_FEUILLE), root, scale=(1.4, 0.5, 0.4))
    for i in range(5):
        a = 2 * math.pi * i / 5
        ball("Petale", w * 0.17, (math.sin(a) * w * 0.2, math.cos(a) * d * 0.2, h - w * 0.15), m("Petale", color), root, scale=(1, 1, 0.5))
    ball("Coeur", w * 0.12, (0, 0, h - w * 0.12), m("Coeur", MOUTARDE if color != MOUTARDE else BOIS_CLAIR), root)


def flower_redA(root, w, h, d):
    _flower(root, w, h, d, ROUGE)


def flower_yellowA(root, w, h, d):
    _flower(root, w, h, d, JAUNE)


def flower_purpleA(root, w, h, d):
    _flower(root, w, h, d, (0.55, 0.25, 0.80))


def fence_planks(root, w, h, d):
    clair = m("Bois_clair", BOIS_CLAIR)
    fonce = m("Bois_fonce", BOIS_FONCE)
    for z in (h * 0.3, h * 0.75):
        box("Traverse", (w, 0.06, 0.1), (0, d * 0.25, z), fonce, root, bevel=0.015)
    for side in (-1, 1):
        box("Poteau", (0.14, 0.14, h), (side * (w / 2 - 0.07), 0, h / 2), fonce, root, bevel=0.02)
    count = 12
    for i in range(count):
        x = -w / 2 + 0.2 + i * (w - 0.4) / (count - 1)
        box("Planche", (0.2, 0.04, h * 0.92), (x, -d * 0.1, h * 0.46), clair, root, bevel=0.015)


# =====================================================================================
#  Camionnette de fuite
# =====================================================================================

def van(root, w, h, d):
    jaune = m("Carrosserie", JAUNE, roughness=0.45)
    noir = m("Noir", NOIR)
    vitre = m("Vitre", (0.1, 0.16, 0.26), roughness=0.15, metallic=0.3)
    wheel_r = 0.36
    body_bottom = 0.28
    cab = d * 0.3
    # Partie arrière (la soute) et cabine plus basse à l'avant (-Y).
    box("Soute", (w, d - cab, h - body_bottom), (0, cab / 2, body_bottom + (h - body_bottom) / 2), jaune, root, bevel=0.1)
    box("Cabine", (w, cab + 0.1, h * 0.72 - body_bottom), (0, -d / 2 + cab / 2, body_bottom + (h * 0.72 - body_bottom) / 2), jaune, root, bevel=0.12)
    box("Bande", (w + 0.01, d - 0.3, 0.18), (0, 0.0, body_bottom + 0.35), noir, root, bevel=0.02)
    box("Pare_brise", (w - 0.2, 0.05, h * 0.25), (0, -d / 2 + 0.1, h * 0.58), vitre, root, bevel=0.02, rotation=(R(-18), 0, 0))
    for side in (-1, 1):
        box("Vitre_porte", (0.04, cab * 0.6, h * 0.22), (side * w / 2, -d / 2 + cab * 0.5, h * 0.55), vitre, root, bevel=0.01)
        # Le déguisement : une fausse entreprise de déménagement.
        text("Enseigne", "DÉMÉNAGEMENTS\nÉCLAIR", 0.22, (side * (w / 2 + 0.006), cab / 2 + 0.05, h * 0.68), noir, root,
             rotation=(R(90), 0, R(90) * side), extrude=0.005)
        for y in (-d / 2 + 0.65, d / 2 - 0.7):
            cylinder("Roue", wheel_r, 0.28, (side * (w / 2 - 0.12), y, wheel_r), noir, root, segments=14, rotation=(0, R(90), 0))
            cylinder("Enjoliveur", wheel_r * 0.5, 0.3, (side * (w / 2 - 0.12), y, wheel_r), m("Inox", INOX, roughness=0.3, metallic=1.0), root,
                     segments=10, rotation=(0, R(90), 0))
    for side in (-1, 1):
        box("Phare", (0.28, 0.05, 0.14), (side * (w / 2 - 0.3), -d / 2 - 0.02, body_bottom + 0.42), m("Phare", CREME, emission=3.0), root, bevel=0.02)
        box("Feu_arriere", (0.12, 0.05, 0.3), (side * (w / 2 - 0.12), d / 2 + 0.01, body_bottom + 0.55), m("Feu", ROUGE, emission=2.0), root, bevel=0.02)
    box("Pare_choc_avant", (w + 0.04, 0.14, 0.18), (0, -d / 2 - 0.02, body_bottom + 0.1), noir, root, bevel=0.04)
    box("Pare_choc_arriere", (w + 0.04, 0.14, 0.18), (0, d / 2 + 0.02, body_bottom + 0.1), noir, root, bevel=0.04)
    box("Calandre", (w * 0.45, 0.04, 0.2), (0, -d / 2 - 0.03, body_bottom + 0.4), noir, root, bevel=0.02)
    box("Joint_portes", (0.03, 0.03, h - body_bottom - 0.3), (0, d / 2 + 0.005, body_bottom + (h - body_bottom) / 2), noir, root, bevel=0)
    text("Logo_arriere", "$", 0.5, (0, d / 2 + 0.015, h * 0.62), noir, root, rotation=(R(90), 0, R(180)), extrude=0.01)


def securityVan(root, w, h, d):
    """Le fourgon de la société de sécurité : les braqueurs attrapés y sont enfermés."""
    blanc = m("Securite_blanc", BLANC, roughness=0.45)
    marine = m("Securite_marine", (0.06, 0.10, 0.30), roughness=0.45)
    noir = m("Noir", NOIR)
    vitre = m("Vitre", (0.1, 0.16, 0.26), roughness=0.15, metallic=0.3)
    wheel_r = 0.36
    body_bottom = 0.28
    cab = d * 0.3
    box("Soute", (w, d - cab, h - body_bottom), (0, cab / 2, body_bottom + (h - body_bottom) / 2), blanc, root, bevel=0.1)
    box("Cabine", (w, cab + 0.1, h * 0.72 - body_bottom), (0, -d / 2 + cab / 2, body_bottom + (h * 0.72 - body_bottom) / 2), blanc, root, bevel=0.12)
    box("Bande", (w + 0.01, d - 0.3, 0.3), (0, 0.0, body_bottom + 0.4), marine, root, bevel=0.02)
    box("Pare_brise", (w - 0.2, 0.05, h * 0.25), (0, -d / 2 + 0.1, h * 0.58), vitre, root, bevel=0.02, rotation=(R(-18), 0, 0))
    for side in (-1, 1):
        box("Vitre_porte", (0.04, cab * 0.6, h * 0.22), (side * w / 2, -d / 2 + cab * 0.5, h * 0.55), vitre, root, bevel=0.01)
        text("Enseigne", "SÉCURITÉ", 0.3, (side * (w / 2 + 0.006), cab / 2 + 0.05, h * 0.7), marine, root,
             rotation=(R(90), 0, R(90) * side), extrude=0.005)
        for y in (-d / 2 + 0.65, d / 2 - 0.7):
            cylinder("Roue", wheel_r, 0.28, (side * (w / 2 - 0.12), y, wheel_r), noir, root, segments=14, rotation=(0, R(90), 0))
            cylinder("Enjoliveur", wheel_r * 0.5, 0.3, (side * (w / 2 - 0.12), y, wheel_r), m("Inox", INOX, roughness=0.3, metallic=1.0), root,
                     segments=10, rotation=(0, R(90), 0))
        box("Phare", (0.28, 0.05, 0.14), (side * (w / 2 - 0.3), -d / 2 - 0.02, body_bottom + 0.42), m("Phare", CREME, emission=3.0), root, bevel=0.02)
    # Portes arrière grillagées, avec un gros cadenas : c'est là qu'on libère les copains.
    for side in (-1, 1):
        box("Porte_arriere", (w / 2 - 0.08, 0.04, h - body_bottom - 0.35), (side * w / 4, d / 2 + 0.01, body_bottom + (h - body_bottom) / 2),
            blanc, root, bevel=0.02)
        box("Grille", (w / 2 - 0.4, 0.02, 0.45), (side * w / 4, d / 2 + 0.035, h * 0.68), m("Grille", GRIS_FONCE, metallic=0.6), root, bevel=0)
    box("Cadenas", (0.14, 0.06, 0.16), (0, d / 2 + 0.06, h * 0.48), m("Cadenas", OR, roughness=0.3, metallic=1.0), root, bevel=0.02)
    box("Gyro", (0.5, 0.2, 0.1), (0, -d * 0.1, h + 0.02), m("Gyro_orange", (1.0, 0.55, 0.05), emission=1.5), root, bevel=0.03)
    box("Pare_choc_avant", (w + 0.04, 0.14, 0.18), (0, -d / 2 - 0.02, body_bottom + 0.1), noir, root, bevel=0.04)
    box("Pare_choc_arriere", (w + 0.04, 0.14, 0.18), (0, d / 2 + 0.02, body_bottom + 0.1), noir, root, bevel=0.04)


# =====================================================================================
#  Alarme et police
# =====================================================================================

def alarmPanel(root, w, h, d):
    """Le boîtier d'alarme, accroché au mur près de l'entrée."""
    box("Boitier", (w, d, h), (0, 0, h / 2), m("Plastique_gris", (0.80, 0.80, 0.76), roughness=0.5), root, bevel=0.02)
    box("Ecran", (w * 0.7, 0.01, h * 0.18), (0, -d / 2 - 0.002, h * 0.8), m("Ecran_vert", (0.2, 0.9, 0.4), emission=2.0), root, bevel=0)
    for row in range(4):
        for col in range(3):
            box("Touche", (w * 0.18, 0.015, h * 0.09), (-w * 0.25 + col * w * 0.25, -d / 2 - 0.005, h * 0.58 - row * h * 0.13),
                m("Touche", GRIS_FONCE), root, bevel=0.004)
    ball("Voyant", w * 0.07, (w * 0.35, -d / 2 - 0.01, h * 0.93), m("Voyant_rouge", ROUGE, emission=3.0), root)
    for i, color in enumerate((ROUGE, BLEU_CANARD, JAUNE)):
        cylinder("Fil", 0.008, h * 0.6, (-w * 0.3 + i * 0.03, d * 0.2, -h * 0.25), m("Fil_%d" % i, color), root, segments=6, bevel=0)


def sirenBox(root, w, h, d):
    """La sirène sur la façade : elle clignote et hurle quand l'alarme sonne."""
    box("Boitier", (w, d, h), (0, 0, h / 2), m("Sirene_blanc", BLANC, roughness=0.4), root, bevel=0.05)
    box("Bande", (w * 1.01, d * 1.01, h * 0.2), (0, 0, h * 0.25), m("Sirene_rouge", ROUGE), root, bevel=0.02)
    cylinder("Feu", w * 0.22, d * 0.4, (0, -d / 2 - 0.02, h * 0.68), m("Feu_sirene", (1.0, 0.25, 0.1), emission=1.0), root,
             segments=12, rotation=(R(90), 0, 0))


def policeCar(root, w, h, d):
    """La voiture de police qui arrive quand le temps est écoulé."""
    blanc = m("Police_blanc", BLANC, roughness=0.4)
    bleu = m("Police_bleu", (0.08, 0.20, 0.65), roughness=0.4)
    noir = m("Noir", NOIR)
    vitre = m("Vitre", (0.1, 0.16, 0.26), roughness=0.15, metallic=0.3)
    wheel_r = 0.33
    base = 0.25
    box("Caisse", (w, d, h * 0.42), (0, 0, base + h * 0.21), blanc, root, bevel=0.12)
    box("Habitacle", (w * 0.88, d * 0.5, h * 0.32), (0, d * 0.05, base + h * 0.42 + h * 0.15), blanc, root, bevel=0.1)
    box("Bande", (w + 0.01, d * 0.9, 0.16), (0, 0, base + h * 0.25), bleu, root, bevel=0.02)
    for side in (-1, 1):
        box("Vitres", (0.03, d * 0.45, h * 0.2), (side * w * 0.44, d * 0.05, base + h * 0.58), vitre, root, bevel=0.01)
        text("Police", "POLICE", 0.24, (side * (w / 2 + 0.006), -d * 0.05, base + h * 0.25), m("Texte_blanc", BLANC), root,
             rotation=(R(90), 0, R(90) * side), extrude=0.005)
        for y in (-d / 2 + 0.7, d / 2 - 0.75):
            cylinder("Roue", wheel_r, 0.26, (side * (w / 2 - 0.12), y, wheel_r), noir, root, segments=14, rotation=(0, R(90), 0))
    box("Pare_brise", (w * 0.8, 0.05, h * 0.25), (0, -d * 0.2, base + h * 0.58), vitre, root, bevel=0.02, rotation=(R(-30), 0, 0))
    box("Lunette", (w * 0.8, 0.05, h * 0.22), (0, d * 0.3, base + h * 0.58), vitre, root, bevel=0.02, rotation=(R(30), 0, 0))
    # Gyrophares : Godot les fait clignoter (le bleu et le rouge s'allument chacun leur tour).
    box("Rampe", (w * 0.6, 0.25, 0.08), (0, d * 0.05, h - 0.06), noir, root, bevel=0.02)
    box("Gyro_bleu", (w * 0.25, 0.22, 0.1), (-w * 0.15, d * 0.05, h - 0.02), m("Gyro_bleu", (0.1, 0.3, 1.0), emission=2.0), root, bevel=0.03)
    box("Gyro_rouge", (w * 0.25, 0.22, 0.1), (w * 0.15, d * 0.05, h - 0.02), m("Gyro_rouge", (1.0, 0.1, 0.1), emission=2.0), root, bevel=0.03)
    for side in (-1, 1):
        box("Phare", (0.3, 0.05, 0.12), (side * (w / 2 - 0.3), -d / 2 - 0.01, base + h * 0.3), m("Phare", CREME, emission=3.0), root, bevel=0.02)


# =====================================================================================
#  Butin (mis à la taille de l'objet par Godot)
# =====================================================================================

def piano(root, w, h, d):
    laque = m("Laque_noire", (0.02, 0.02, 0.025), roughness=0.2)
    leg_h = h * 0.5
    body_h = h * 0.28
    # Caisse : un rectangle à l'avant et une « queue » arrondie à l'arrière.
    box("Caisse", (w, d * 0.55, body_h), (0, -d * 0.2, leg_h + body_h / 2), laque, root, bevel=0.04)
    cylinder("Queue", w * 0.5, body_h, (0, d * 0.15, leg_h + body_h / 2), laque, root, segments=16, bevel=0.03)
    # Couvercle ouvert, tenu par sa béquille.
    box("Couvercle", (w * 0.95, d * 0.8, 0.03), (w * 0.05, d * 0.08, leg_h + body_h + 0.28), laque, root, bevel=0.01,
        rotation=(0, R(-24), 0))
    box("Bequille", (0.02, 0.02, 0.5), (w * 0.38, d * 0.05, leg_h + body_h + 0.2), m("Or", OR, roughness=0.3, metallic=1.0), root, bevel=0)
    box("Clavier", (w * 0.85, d * 0.16, 0.06), (0, -d / 2 + d * 0.08, leg_h + body_h * 0.55), m("Touches", BLANC, roughness=0.3), root, bevel=0.01)
    for i in range(14):
        if i % 7 in (2, 6):
            continue
        box("Touche_noire", (0.025, d * 0.09, 0.025), (-w * 0.4 + i * w * 0.06 + w * 0.03, -d / 2 + d * 0.1, leg_h + body_h * 0.55 + 0.04),
            laque, root, bevel=0)
    for x, y in ((-w * 0.4, -d * 0.35), (w * 0.4, -d * 0.35), (0, d * 0.38)):
        cylinder("Pied", 0.05, leg_h, (x, y, leg_h / 2), laque, root, segments=8, radius_top=0.07)
    box("Pedalier", (0.18, 0.06, 0.2), (0, -d * 0.2, 0.15), laque, root, bevel=0.01)
    for i in range(3):
        box("Pedale", (0.03, 0.07, 0.015), (-0.05 + i * 0.05, -d * 0.25, 0.06), m("Or", OR, roughness=0.3, metallic=1.0), root, bevel=0)


def safe(root, w, h, d):
    acier = m("Acier", GRIS_FONCE, roughness=0.45, metallic=0.7)
    box("Coffre", (w, d, h * 0.92), (0, 0, h * 0.08 + h * 0.46), acier, root, bevel=0.06)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Patin", (0.08, 0.08, h * 0.08), (x * (w / 2 - 0.08), y * (d / 2 - 0.08), h * 0.04), m("Noir", NOIR), root, bevel=0.01)
    box("Porte", (w * 0.8, 0.04, h * 0.75), (0, -d / 2 - 0.01, h * 0.54), m("Acier_clair", GRIS, roughness=0.4, metallic=0.8), root, bevel=0.03)
    cylinder("Molette", w * 0.13, 0.05, (-w * 0.12, -d / 2 - 0.05, h * 0.6), m("Or", OR, roughness=0.3, metallic=1.0), root,
             segments=16, rotation=(R(90), 0, 0))
    cylinder("Poignee", 0.025, 0.12, (w * 0.22, -d / 2 - 0.08, h * 0.55), m("Inox", INOX, roughness=0.3, metallic=1.0), root,
             segments=8, rotation=(R(90), 0, 0))
    box("Levier", (0.04, 0.03, 0.2), (w * 0.22, -d / 2 - 0.14, h * 0.55), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.01)


def painting(root, w, h, d):
    # Une œuvre originale : un coucher de soleil sur des collines, en aplats de couleurs.
    box("Cadre", (w, d, h), (0, 0, h / 2), m("Cadre_or", OR, roughness=0.35, metallic=0.8), root, bevel=0.02)
    face = -d / 2 - 0.004
    box("Ciel", (w * 0.84, 0.01, h * 0.8), (0, face, h / 2), m("Ciel_orange", (0.98, 0.55, 0.25)), root, bevel=0)
    box("Ciel_haut", (w * 0.84, 0.012, h * 0.3), (0, face - 0.001, h * 0.75), m("Ciel_violet", (0.45, 0.22, 0.55)), root, bevel=0)
    ball("Soleil", h * 0.12, (w * 0.15, face - 0.005, h * 0.52), m("Soleil", JAUNE, emission=0.5), root, scale=(1, 0.1, 1))
    for i, (x, s, color) in enumerate(((-0.25, 0.35, VERT_SAPIN), (0.2, 0.3, (0.18, 0.40, 0.22)), (-0.02, 0.25, BLEU_NUIT))):
        box("Colline", (w * s, 0.014, w * s), (w * x, face - 0.002 - i * 0.001, h * 0.18), m("Colline_%d" % i, color), root,
            bevel=0, rotation=(0, R(45), 0))
    box("Cache", (w, 0.03, h * 0.12), (0, face, h * 0.04), m("Cadre_or", OR, roughness=0.35, metallic=0.8), root, bevel=0.01)


def vase(root, w, h, d):
    profile = [(0.18, 0.0), (0.3, 0.08), (0.48, 0.35), (0.42, 0.62), (0.2, 0.82), (0.16, 0.92), (0.24, 1.0)]
    lathe("Vase", [(r * w, z * h) for r, z in profile], (0, 0, 0), m("Porcelaine", BLANC, roughness=0.25), root, segments=16)
    for z0, z1, r0, r1 in ((0.3, 0.38, 0.47, 0.48), (0.56, 0.62, 0.44, 0.42)):
        lathe("Motif", [(r0 * w + 0.004, z0 * h), (r1 * w + 0.004, z1 * h)], (0, 0, 0), m("Bleu_ming", (0.10, 0.22, 0.65), roughness=0.25), root,
              segments=16)


def jewels(root, w, h, d):
    box("Ecrin", (w, d, h * 0.55), (0, 0, h * 0.275), m("Velours_rouge", BORDEAUX, roughness=0.9), root, bevel=0.015)
    box("Couvercle", (w, 0.02, h * 0.6), (0, d / 2, h * 0.55 + h * 0.28), m("Velours_rouge", BORDEAUX, roughness=0.9), root, bevel=0.008,
        rotation=(R(-15), 0, 0))
    gems = ((ROUGE, -0.3), (BLEU_CIEL, 0.0), (VERT_FEUILLE, 0.3))
    for color, x in gems:
        ball("Pierre", w * 0.1, (w * x, -d * 0.1, h * 0.6), m("Pierre_%s" % str(color), color, roughness=0.1, emission=0.4), root)
    for i in range(10):
        a = math.pi * i / 9
        ball("Perle", w * 0.04, (math.cos(a) * w * 0.35, d * 0.15 - math.sin(a) * d * 0.2, h * 0.57), m("Or", OR, roughness=0.3, metallic=1.0), root)


def watch(root, w, h, d):
    gold = m("Or", OR, roughness=0.3, metallic=1.0)
    box("Bracelet", (w * 0.4, d, h * 0.3), (0, 0, h * 0.15), gold, root, bevel=0.005)
    cylinder("Boitier", w * 0.4, h * 0.7, (0, 0, h * 0.35), gold, root, segments=16, bevel=0.005)
    cylinder("Cadran", w * 0.32, 0.005, (0, 0, h * 0.7 + 0.002), m("Cadran", CREME, roughness=0.3), root, segments=16, bevel=0)
    box("Aiguille", (0.006, w * 0.26, 0.004), (0, w * 0.1, h * 0.71), m("Noir", NOIR), root, bevel=0)
    box("Aiguille2", (w * 0.2, 0.006, 0.004), (w * 0.08, 0, h * 0.712), m("Noir", NOIR), root, bevel=0)


def console(root, w, h, d):
    box("Console", (w, d, h * 0.7), (0, 0, h * 0.35), m("Plastique_blanc", BLANC, roughness=0.4), root, bevel=0.02)
    box("Dessus", (w * 0.9, d * 0.9, 0.01), (0, 0, h * 0.7), m("Plastique_noir", NOIR, roughness=0.3), root, bevel=0)
    box("Voyant", (w * 0.3, 0.01, 0.015), (-w * 0.25, -d / 2 - 0.003, h * 0.4), m("Voyant", BLEU_CIEL, emission=4.0), root, bevel=0)
    # La manette posée dessus.
    box("Manette", (w * 0.4, d * 0.25, h * 0.25), (w * 0.15, -d * 0.05, h * 0.82), m("Plastique_noir", NOIR, roughness=0.3), root, bevel=0.02)
    for x, color in ((0.27, ROUGE), (0.31, JAUNE)):
        ball("Bouton", 0.012, (w * x, -d * 0.08, h * 0.96), m("Bouton_%s" % str(color), color), root)


def cash(root, w, h, d):
    """Une liasse de billets, avec sa bande de papier."""
    vert = m("Billets", (0.45, 0.72, 0.42), roughness=0.9)
    for i in range(4):
        box("Billets", (w * 0.98, d * 0.98, h * 0.22), (0.003 * (i % 2), 0, h * 0.11 + i * h * 0.24), vert, root, bevel=0.003)
    box("Bande", (w * 0.25, d + 0.004, h + 0.004), (0, 0, h / 2), m("Bande", CREME), root, bevel=0.002)
    text("Symbole", "$", h * 0.9, (w * 0.3, 0, h + 0.002), m("Encre", VERT_SAPIN), root, rotation=(0, 0, 0), extrude=0.001)


def necklace(root, w, h, d):
    """Un collier de diamants dans son écrin ouvert."""
    box("Ecrin", (w, d, h * 0.5), (0, 0, h * 0.25), m("Ecrin_bleu", BLEU_NUIT, roughness=0.9), root, bevel=0.01)
    box("Couvercle", (w, 0.015, h * 0.9), (0, d / 2, h * 0.5 + h * 0.4), m("Ecrin_bleu", BLEU_NUIT, roughness=0.9), root, bevel=0.005,
        rotation=(R(-20), 0, 0))
    for i in range(12):
        a = math.pi * (0.1 + 0.8 * i / 11)
        ball("Diamant", w * 0.05, (math.cos(a) * w * 0.35, -math.sin(a) * d * 0.3 + d * 0.1, h * 0.52),
             m("Diamant", (0.85, 0.95, 1.0), roughness=0.05, emission=0.6), root)
    ball("Pendentif", w * 0.09, (0, -d * 0.25, h * 0.53), m("Rubis", ROUGE, roughness=0.05, emission=0.5), root)


def statue(root, w, h, d):
    """Une statue en bronze : un lion assis, style trapu."""
    # Peu métallique : sans reflets du ciel la nuit, un vrai métal paraîtrait noir.
    bronze = m("Bronze", (0.72, 0.47, 0.22), roughness=0.45, metallic=0.35)
    box("Socle", (w, d, h * 0.12), (0, 0, h * 0.06), m("Marbre_noir", GRIS_FONCE, roughness=0.3), root, bevel=0.02)
    box("Corps", (w * 0.6, d * 0.8, h * 0.4), (0, d * 0.05, h * 0.12 + h * 0.2), bronze, root, bevel=0.06)
    box("Poitrail", (w * 0.55, d * 0.4, h * 0.45), (0, -d * 0.18, h * 0.12 + h * 0.3), bronze, root, bevel=0.06)
    ball("Criniere", w * 0.38, (0, -d * 0.22, h * 0.72), bronze, root, scale=(1, 0.8, 1))
    box("Tete", (w * 0.4, d * 0.35, h * 0.24), (0, -d * 0.38, h * 0.74), bronze, root, bevel=0.05)
    box("Museau", (w * 0.22, d * 0.12, h * 0.1), (0, -d * 0.55, h * 0.69), bronze, root, bevel=0.02)
    for side in (-1, 1):
        box("Patte", (w * 0.12, d * 0.14, h * 0.32), (side * w * 0.15, -d * 0.4, h * 0.28), bronze, root, bevel=0.03)
        ball("Oreille", w * 0.06, (side * w * 0.16, -d * 0.32, h * 0.88), bronze, root)
    cylinder("Queue", w * 0.04, h * 0.3, (w * 0.25, d * 0.4, h * 0.3), bronze, root, segments=6, rotation=(R(30), 0, 0))


def guitar(root, w, h, d):
    """Une guitare électrique de collection, debout."""
    laque = m("Laque_rouge", ROUGE, roughness=0.2)
    box("Corps", (w, d * 0.6, h * 0.34), (0, 0, h * 0.17), laque, root, bevel=0.06)
    box("Taille", (w * 0.75, d * 0.6, h * 0.12), (0, 0, h * 0.36), laque, root, bevel=0.04)
    box("Plaque", (w * 0.5, 0.01, h * 0.2), (0, -d * 0.3 - 0.002, h * 0.2), m("Plaque_blanche", BLANC), root, bevel=0.01)
    box("Manche", (w * 0.14, d * 0.4, h * 0.5), (0, 0, h * 0.62), m("Bois_fonce", BOIS_FONCE), root, bevel=0.01)
    box("Tete", (w * 0.22, d * 0.4, h * 0.12), (0, 0, h * 0.93), m("Laque_noire", NOIR, roughness=0.2), root, bevel=0.02)
    for i in range(3):
        box("Micro", (w * 0.4, 0.012, 0.035), (0, -d * 0.3 - 0.006, h * (0.12 + i * 0.07)), m("Chrome", INOX, roughness=0.2, metallic=1.0), root, bevel=0)


def goldBar(root, w, h, d):
    """Un lingot d'or."""
    gold = m("Or_lingot", OR, roughness=0.25, metallic=1.0)
    box("Lingot", (w, d, h), (0, 0, h / 2), gold, root, bevel=min(w, d, h) * 0.25)
    text("Poincon", "1 kg", h * 0.6, (0, 0, h + 0.001), m("Or_fonce", (0.7, 0.5, 0.08), roughness=0.3, metallic=1.0), root,
         rotation=(0, 0, 0), extrude=0.001)


def television(root, w, h, d):
    box("Ecran", (w, d * 0.25, h * 0.85), (0, 0, h * 0.15 + h * 0.425), m("Plastique_noir", NOIR, roughness=0.3), root, bevel=0.02)
    box("Image", (w * 0.92, 0.01, h * 0.75), (0, -d * 0.125 - 0.004, h * 0.15 + h * 0.425), m("Image_tele", (0.15, 0.25, 0.55), emission=1.5), root, bevel=0)
    box("Pied", (0.08, 0.08, h * 0.15), (0, 0, h * 0.075), m("Plastique_noir", NOIR, roughness=0.3), root, bevel=0.01)
    box("Socle", (w * 0.4, d, 0.03), (0, 0, 0.015), m("Plastique_noir", NOIR, roughness=0.3), root, bevel=0.01)


def laptop(root, w, h, d):
    alu = m("Aluminium", INOX, roughness=0.35, metallic=0.8)
    box("Base", (w, d * 0.6, 0.03), (0, -d * 0.2, 0.015), alu, root, bevel=0.008)
    box("Clavier", (w * 0.85, d * 0.35, 0.005), (0, -d * 0.24, 0.031), m("Clavier", GRIS_FONCE), root, bevel=0)
    box("Ecran", (w, 0.02, h * 0.95), (0, d * 0.15, h * 0.5), alu, root, bevel=0.008, rotation=(R(-15), 0, 0))
    box("Image", (w * 0.88, 0.005, h * 0.8), (0, d * 0.135, h * 0.5), m("Image_portable", (0.2, 0.45, 0.75), emission=1.5), root, bevel=0,
        rotation=(R(-15), 0, 0))


def logoBag(root, w, h, d):
    """Le logo de BUTIN : un gros sac de butin jaune, noué d'une corde noire, avec un « $ »."""
    toile = m("Toile_jaune", JAUNE, roughness=0.9)
    noir = m("Noir_logo", NOIR, roughness=0.6)
    sx = w / 0.92
    sz = h / 1.1
    profil = [(0.05, 0.0), (0.33, 0.03), (0.44, 0.16), (0.46, 0.36), (0.42, 0.54), (0.30, 0.68),
              (0.15, 0.78), (0.12, 0.84), (0.17, 0.92), (0.24, 1.0), (0.22, 1.06), (0.08, 1.09)]
    lathe("Sac", [(r * sx, z * sz) for r, z in profil], (0, 0, 0), toile, root, segments=14)
    # La corde nouée au col du sac, et ses deux bouts qui pendent.
    lathe("Corde", [(0.135 * sx, 0.79 * sz), (0.15 * sx, 0.8 * sz), (0.15 * sx, 0.86 * sz), (0.135 * sx, 0.87 * sz)],
          (0, 0, 0), noir, root, segments=14)
    for side in (-1, 1):
        cylinder("Bout", 0.025 * sx, 0.22 * sz, (side * 0.07 * sx, -0.16 * sx, 0.72 * sz), noir, root, segments=6,
                 rotation=(R(-15), R(side * 20), 0))
    # Le « $ » sur le devant, et deux pièces recousues pour faire « vieux sac ».
    text("Dollar", "$", 0.55 * sz, (0, -0.445 * sx, 0.36 * sz), noir, root, extrude=0.03)
    box("Piece", (0.14 * sx, 0.03, 0.11 * sz), (0.22 * sx, -0.39 * sx, 0.2 * sz), m("Piece_ocre", MOUTARDE, roughness=0.9),
        root, bevel=0.01, rotation=(0, R(-8), R(35)))


# =====================================================================================
#  L'entrepôt du port
# =====================================================================================

def _container(root, w, h, d, color):
    """Un conteneur maritime : tôle ondulée, portes à l'arrière (+Y), coins renforcés."""
    tole = m("Tole_" + str(color), color, roughness=0.6)
    sombre = m("Tole_sombre_" + str(color), tuple(c * 0.6 for c in color), roughness=0.6)
    noir = m("Noir", NOIR)
    box("Caisse", (w, d, h), (0, 0, h / 2), tole, root, bevel=0.03)
    # Les ondulations des grands côtés et du toit.
    ribs = int(d / 0.32)
    for i in range(ribs):
        y = -d / 2 + 0.25 + i * (d - 0.5) / max(ribs - 1, 1)
        for side in (-1, 1):
            box("Onde", (0.04, 0.12, h - 0.25), (side * (w / 2 + 0.01), y, h / 2), sombre, root, bevel=0.01)
        box("Onde_toit", (w - 0.2, 0.12, 0.03), (0, y, h + 0.005), sombre, root, bevel=0.01)
    # Les portes : deux battants, quatre barres de fermeture.
    box("Portes", (w - 0.12, 0.04, h - 0.2), (0, d / 2 + 0.01, h / 2), sombre, root, bevel=0.01)
    box("Joint", (0.03, 0.05, h - 0.2), (0, d / 2 + 0.02, h / 2), noir, root, bevel=0)
    for x in (-0.75, -0.3, 0.3, 0.75):
        cylinder("Barre", 0.025, h - 0.3, (x * w / 2, d / 2 + 0.06, h / 2), m("Inox", INOX, roughness=0.3, metallic=1.0), root, segments=6)
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (0.08, h - 0.08):
                box("Coin", (0.18, 0.18, 0.16), (x * (w / 2 - 0.06), y * (d / 2 - 0.06), z), noir, root, bevel=0.02)


def containerRed(root, w, h, d):
    _container(root, w, h, d, ROUGE)


def containerBlue(root, w, h, d):
    _container(root, w, h, d, BLEU_CANARD)


def containerGreen(root, w, h, d):
    _container(root, w, h, d, VERT_SAPIN)


def containerYellow(root, w, h, d):
    _container(root, w, h, d, MOUTARDE)


def forklift(root, w, h, d):
    """Le chariot élévateur, sans ses fourches (elles montent et descendent dans le jeu)."""
    orange = m("Orange_chariot", (0.95, 0.42, 0.05), roughness=0.5)
    noir = m("Noir", NOIR)
    gris = m("Gris_fonce", GRIS_FONCE, roughness=0.5)
    wheel = 0.3
    box("Chassis", (w, d * 0.7, 0.55), (0, d * 0.1, wheel + 0.2), orange, root, bevel=0.06)
    box("Contrepoids", (w, d * 0.22, 0.75), (0, d * 0.4, wheel + 0.35), gris, root, bevel=0.1)
    box("Siege", (w * 0.45, 0.45, 0.12), (0, d * 0.15, wheel + 0.55), noir, root, bevel=0.04)
    box("Dossier", (w * 0.45, 0.1, 0.5), (0, d * 0.32, wheel + 0.8), noir, root, bevel=0.04)
    cylinder("Volant", 0.17, 0.04, (0, -d * 0.08, wheel + 0.95), noir, root, segments=12, rotation=(R(-40), 0, 0))
    box("Colonne", (0.06, 0.06, 0.5), (0, -d * 0.1, wheel + 0.65), noir, root, bevel=0.01)
    # Le toit de protection sur quatre montants.
    for x in (-1, 1):
        for y in (-d * 0.12, d * 0.3):
            box("Montant", (0.07, 0.07, h - wheel - 0.45), (x * (w / 2 - 0.08), y, wheel + 0.45 + (h - wheel - 0.45) / 2), noir, root, bevel=0.01)
    box("Toit", (w, d * 0.48, 0.06), (0, d * 0.09, h - 0.03), noir, root, bevel=0.01)
    # Le mât à l'avant (-Y), sur lequel glissent les fourches.
    for x in (-1, 1):
        box("Mat", (0.1, 0.12, h - 0.1), (x * w * 0.28, -d * 0.3, (h - 0.1) / 2 + 0.05), gris, root, bevel=0.01)
    box("Traverse", (w * 0.66, 0.1, 0.1), (0, -d * 0.3, h - 0.1), gris, root, bevel=0.01)
    for x in (-1, 1):
        for y in (-d * 0.22, d * 0.32):
            cylinder("Roue", wheel, 0.26, (x * (w / 2 - 0.1), y, wheel), noir, root, segments=12, rotation=(0, R(90), 0))
    box("Gyrophare_socle", (0.12, 0.12, 0.05), (0, d * 0.25, h + 0.02), noir, root, bevel=0.01)
    ball("Gyrophare", 0.08, (0, d * 0.25, h + 0.09), m("Gyrophare", MOUTARDE, emission=2.0), root)


def forkliftForks(root, w, h, d):
    """Les fourches du chariot : un tablier et deux bras, pointés vers l'avant (-Y)."""
    gris = m("Gris_fonce", GRIS_FONCE, roughness=0.5)
    box("Tablier", (w, 0.06, h), (0, d / 2 - 0.03, h / 2), gris, root, bevel=0.01)
    for x in (-1, 1):
        box("Fourche", (0.12, d, 0.05), (x * w * 0.3, 0, 0.025), gris, root, bevel=0.01)


def palletRack(root, w, h, d):
    """Un rayonnage d'entrepôt : montants bleus, lisses orange, plateaux en bois."""
    bleu = m("Bleu_rayon", (0.1, 0.3, 0.7), roughness=0.5)
    orange = m("Orange_lisse", (0.95, 0.45, 0.05), roughness=0.5)
    bois = m("Bois_clair", BOIS_CLAIR)
    for x in (-1, 1):
        for y in (-1, 1):
            box("Montant", (0.08, 0.08, h), (x * (w / 2 - 0.04), y * (d / 2 - 0.04), h / 2), bleu, root, bevel=0.01)
    for z in (0.15, h * 0.45, h * 0.85):
        for y in (-1, 1):
            box("Lisse", (w, 0.06, 0.1), (0, y * (d / 2 - 0.04), z), orange, root, bevel=0.01)
        box("Plateau", (w - 0.1, d - 0.1, 0.03), (0, 0, z + 0.06), bois, root, bevel=0.005)


def pallet(root, w, h, d):
    bois = m("Bois_palette", (0.72, 0.55, 0.35))
    for x in (-1, 0, 1):
        box("Bloc", (0.12, d, h * 0.5), (x * (w / 2 - 0.06), 0, h * 0.25), bois, root, bevel=0.01)
    for i in range(5):
        box("Planche", (w, 0.14, h * 0.25), (0, -d / 2 + 0.07 + i * (d - 0.14) / 4, h * 0.875), bois, root, bevel=0.01)


def woodCrate(root, w, h, d):
    bois = m("Bois_caisse", (0.7, 0.5, 0.28))
    fonce = m("Bois_fonce", BOIS_FONCE)
    box("Caisse", (w, d, h), (0, 0, h / 2), bois, root, bevel=0.03)
    for side in (-1, 1):
        box("Traverse", (w + 0.02, 0.06, 0.1), (0, side * (d / 2 + 0.0), h * 0.5), fonce, root, bevel=0.01)
        box("Diagonale", (w * 1.25, 0.04, 0.09), (0, side * (d / 2 + 0.01), h * 0.5), fonce, root, bevel=0.01, rotation=(0, R(40), 0))
    text("Marque", "FRAGILE", min(w, h) * 0.16, (0, -d / 2 - 0.03, h * 0.78), m("Rouge", ROUGE), root, extrude=0.004)


def cardboardBox(root, w, h, d):
    carton = m("Carton", (0.72, 0.55, 0.35), roughness=0.95)
    box("Carton", (w, d, h), (0, 0, h / 2), carton, root, bevel=0.01)
    box("Scotch", (0.08, d + 0.01, 0.01), (0, 0, h + 0.002), m("Scotch", (0.85, 0.7, 0.45)), root, bevel=0)
    box("Fleches", (w * 0.2, 0.01, h * 0.25), (w * 0.3, -d / 2 - 0.003, h * 0.7), m("Encre", NOIR), root, bevel=0)


def bollard(root, w, h, d):
    """Une bitte d'amarrage du quai (en fonte noire)."""
    noir = m("Fonte", GRIS_FONCE, roughness=0.5, metallic=0.4)
    cylinder("Pied", w * 0.35, h * 0.8, (0, 0, h * 0.4), noir, root, segments=12)
    cylinder("Tete", w * 0.5, h * 0.2, (0, 0, h * 0.9), noir, root, segments=12)


def craneHook(root, w, h, d):
    """Le crochet de la grue, jaune et noir."""
    jaune = m("Jaune_grue", JAUNE, roughness=0.5)
    noir = m("Noir", NOIR)
    box("Moufle", (w, d, h * 0.45), (0, 0, h * 0.75), jaune, root, bevel=0.04)
    for i in range(3):
        box("Rayure", (w + 0.01, d + 0.01, h * 0.05), (0, 0, h * 0.6 + i * h * 0.1), noir, root, bevel=0)
    cylinder("Axe", w * 0.08, h * 0.3, (0, 0, h * 0.4), noir, root, segments=8)
    lathe("Crochet", [(w * 0.05, 0.0), (w * 0.2, h * 0.05), (w * 0.22, h * 0.18), (w * 0.08, h * 0.26)], (0, 0, 0), noir, root, segments=10)


def phonePallet(root, w, h, d):
    """Une palette de cartons de téléphones, cerclée de sangles."""
    pallet(root, w, 0.15, d)
    carton = m("Carton", (0.72, 0.55, 0.35), roughness=0.95)
    for x in (-1, 1):
        for y in (-1, 1):
            for z in range(3):
                box("Carton", (w / 2 - 0.02, d / 2 - 0.02, (h - 0.15) / 3 - 0.02),
                    (x * w / 4, y * d / 4, 0.15 + (h - 0.15) / 6 + z * (h - 0.15) / 3), carton, root, bevel=0.01)
    for side in (-1, 1):
        box("Logo", (0.3, 0.01, 0.2), (side * w / 4, -d / 2 - 0.01, 0.15 + (h - 0.15) * 0.5), m("Logo_tel", (0.15, 0.4, 0.9), emission=0.5), root, bevel=0)
    for x in (-0.3, 0.3):
        box("Sangle", (0.04, d + 0.02, 0.02), (x * w, 0, h + 0.005), m("Sangle", NOIR), root, bevel=0)
        box("Sangle_avant", (0.04, 0.02, h - 0.15), (x * w, -d / 2 - 0.005, 0.15 + (h - 0.15) / 2), m("Sangle", NOIR), root, bevel=0)


def boatMotor(root, w, h, d):
    """Un moteur de bateau hors-bord, tout neuf."""
    blanc = m("Capot_blanc", BLANC, roughness=0.3)
    noir = m("Noir", NOIR)
    box("Capot", (w, d, h * 0.3), (0, 0, h * 0.82), blanc, root, bevel=0.1)
    box("Bande", (w + 0.01, d * 0.7, 0.05), (0, 0, h * 0.75), m("Bande_rouge", ROUGE), root, bevel=0.01)
    box("Embase", (w * 0.6, d * 0.6, h * 0.12), (0, 0, h * 0.62), noir, root, bevel=0.04)
    box("Arbre", (w * 0.3, d * 0.35, h * 0.5), (0, 0, h * 0.32), noir, root, bevel=0.03)
    box("Aileron", (0.03, d * 0.6, h * 0.08), (0, d * 0.05, h * 0.1), noir, root, bevel=0.01)
    for a in range(3):
        box("Pale", (0.05, 0.22, 0.08), (0, d * 0.35, h * 0.12), m("Inox", INOX, roughness=0.3, metallic=1.0), root, bevel=0.01,
            rotation=(R(a * 120), 0, 0))
    box("Barre", (0.05, d * 0.7, 0.05), (0, -d * 0.6, h * 0.7), noir, root, bevel=0.01)


def wineCrate(root, w, h, d):
    """Une caisse de grands crus : six bouteilles dans du bois clair."""
    bois = m("Bois_clair", BOIS_CLAIR)
    verre = m("Verre_vin", (0.08, 0.22, 0.1), roughness=0.15, metallic=0.2)
    box("Fond", (w, d, h * 0.6), (0, 0, h * 0.3), bois, root, bevel=0.02)
    for x in (-1, 0, 1):
        for y in (-1, 1):
            cylinder("Goulot", 0.035, h * 0.45, (x * w * 0.3, y * d * 0.22, h * 0.72), verre, root, segments=8)
            cylinder("Capsule", 0.038, 0.05, (x * w * 0.3, y * d * 0.22, h * 0.96), m("Capsule", BORDEAUX), root, segments=8)
    text("Cru", "GRAND CRU", h * 0.15, (0, -d / 2 - 0.01, h * 0.3), m("Encre", NOIR), root, extrude=0.003)


def watchBox(root, w, h, d):
    """Le coffret de montres de luxe : cuir noir, filets dorés, fermoir."""
    cuir = m("Cuir_noir", NOIR, roughness=0.4)
    dore = m("Or", OR, roughness=0.3, metallic=0.9)
    box("Coffret", (w, d, h * 0.65), (0, 0, h * 0.325), cuir, root, bevel=0.03)
    box("Couvercle", (w + 0.01, d + 0.01, h * 0.35), (0, 0, h * 0.82), cuir, root, bevel=0.05)
    box("Filet", (w + 0.02, d + 0.02, 0.015), (0, 0, h * 0.65), dore, root, bevel=0)
    box("Fermoir", (0.08, 0.02, 0.07), (0, -d / 2 - 0.01, h * 0.65), dore, root, bevel=0.01)
    text("Marque", "BUTIN & FILS", h * 0.16, (0, 0, h + 0.002), dore, root, rotation=(0, 0, 0), extrude=0.002)


def parrotCage(root, w, h, d):
    """Une cage dorée et son perroquet multicolore (le perroquet bavard du notaire)."""
    dore = m("Laiton", OR, roughness=0.35, metallic=0.8)
    cylinder("Socle", w * 0.5, h * 0.06, (0, 0, h * 0.03), m("Bois_fonce", BOIS_FONCE), root, segments=16)
    for i in range(12):
        a = 2 * math.pi * i / 12
        cylinder("Barreau", 0.008, h * 0.7, (math.cos(a) * w * 0.45, math.sin(a) * d * 0.45, h * 0.41), dore, root, segments=4)
    lathe("Dome", [(w * 0.46, h * 0.76), (w * 0.38, h * 0.86), (w * 0.2, h * 0.93), (0.02, h * 0.95)], (0, 0, 0), dore, root, segments=16)
    cylinder("Anneau", 0.03, 0.06, (0, 0, h * 0.97), dore, root, segments=8, rotation=(R(90), 0, 0))
    cylinder("Perchoir", 0.012, w * 0.8, (0, 0, h * 0.35), m("Bois_clair", BOIS_CLAIR), root, segments=6, rotation=(0, R(90), 0))
    # Le perroquet : corps rouge, ailes vertes et bleues, bec jaune, queue longue.
    rouge = m("Plumes_rouges", ROUGE, roughness=0.8)
    ball("Corps", w * 0.13, (0, 0, h * 0.46), rouge, root, scale=(0.9, 0.8, 1.3))
    ball("Tete", w * 0.1, (0, -d * 0.04, h * 0.6), rouge, root)
    for side in (-1, 1):
        ball("Aile", w * 0.08, (side * w * 0.1, d * 0.02, h * 0.46), m("Plumes_vertes", VERT_FEUILLE), root, scale=(0.5, 1.0, 1.4))
        ball("Oeil", 0.015, (side * w * 0.05, -d * 0.12, h * 0.62), m("Noir", NOIR), root)
    box("Bec", (0.04, 0.06, 0.05), (0, -d * 0.15, h * 0.58), m("Bec", MOUTARDE), root, bevel=0.01, rotation=(R(-20), 0, 0))
    box("Queue", (0.05, 0.03, h * 0.2), (0, d * 0.1, h * 0.33), m("Plumes_bleues", (0.15, 0.35, 0.85)), root, bevel=0.01, rotation=(R(25), 0, 0))


def nitroBottle(root, w, h, d):
    """La bouteille de nitroglycérine : un ballon de verre au liquide vert, étiquette DANGER."""
    verre = m("Verre_nitro", (0.75, 0.9, 0.85), roughness=0.1, metallic=0.1)
    liquide = m("Nitro", (0.35, 0.95, 0.25), emission=2.5)
    lathe("Liquide", [(w * 0.05, h * 0.02), (w * 0.4, h * 0.1), (w * 0.44, h * 0.3), (w * 0.3, h * 0.45), (w * 0.05, h * 0.46)],
          (0, 0, 0), liquide, root, segments=14)
    lathe("Ballon", [(w * 0.1, 0.0), (w * 0.47, h * 0.12), (w * 0.5, h * 0.32), (w * 0.35, h * 0.5), (w * 0.14, h * 0.62),
                     (w * 0.13, h * 0.85), (w * 0.16, h * 0.9)], (0, 0, 0), verre, root, segments=14)
    cylinder("Bouchon", w * 0.14, h * 0.1, (0, 0, h * 0.95), m("Liege", (0.7, 0.5, 0.3)), root, segments=10)
    box("Etiquette", (w * 0.5, 0.01, h * 0.16), (0, -d * 0.49, h * 0.3), m("Etiquette_jaune", JAUNE), root, bevel=0)
    for i in range(4):
        box("Rayure", (w * 0.05, 0.012, h * 0.16), (-w * 0.18 + i * w * 0.12, -d * 0.495, h * 0.3), m("Noir", NOIR), root, bevel=0,
            rotation=(0, R(25), 0))
    text("Mot", "NITRO", h * 0.07, (0, -d * 0.5, h * 0.42), m("Noir", NOIR), root, extrude=0.002)


def aquarium(root, w, h, d):
    """L'aquarium du yacht et son poisson rare (doré, à longues nageoires)."""
    noir = m("Meuble_laque", NOIR, roughness=0.3)
    verre = m("Verre_aquarium", (0.7, 0.9, 0.95), roughness=0.05, metallic=0.1)
    eau = m("Eau_aquarium", (0.15, 0.55, 0.85), emission=0.8)
    box("Meuble", (w, d, h * 0.35), (0, 0, h * 0.175), noir, root, bevel=0.03)
    box("Eau", (w - 0.1, d - 0.1, h * 0.55), (0, 0, h * 0.35 + h * 0.29), eau, root, bevel=0.01)
    for x in (-1, 1):
        box("Montant", (0.04, d, h * 0.62), (x * (w / 2 - 0.02), 0, h * 0.35 + h * 0.31), verre, root, bevel=0.005)
    box("Couvercle", (w, d, 0.05), (0, 0, h - 0.025), noir, root, bevel=0.01)
    box("Lampe", (w * 0.8, d * 0.3, 0.02), (0, 0, h - 0.06), m("Lampe_aqua", (0.8, 0.95, 1.0), emission=3.0), root, bevel=0)
    for i, x in enumerate((-0.3, 0.1, 0.35)):
        ball("Rocher", 0.08 + i * 0.02, (x * w, d * 0.1, h * 0.38), m("Rocher", (0.45, 0.4, 0.35)), root, scale=(1.4, 1.0, 0.8))
    for x in (-0.2, 0.25):
        cylinder("Algue", 0.015, h * 0.25, (x * w, -d * 0.15, h * 0.48), m("Algue", VERT_FEUILLE), root, segments=5)
    # Le poisson rare : doré, avec de grandes nageoires bleues.
    ball("Poisson", 0.07, (0.05 * w, 0, h * 0.62), m("Poisson_or", OR, emission=0.6), root, scale=(1.6, 0.6, 1.0))
    box("Nageoire", (0.08, 0.01, 0.1), (-0.05 * w - 0.06, 0, h * 0.62), m("Nageoire", (0.2, 0.5, 1.0)), root, bevel=0.005,
        rotation=(0, R(20), 0))


def champagne(root, w, h, d):
    """Un magnum de champagne millésimé, coiffe dorée."""
    verre = m("Verre_champagne", (0.06, 0.18, 0.1), roughness=0.15, metallic=0.2)
    lathe("Bouteille", [(w * 0.45, 0.0), (w * 0.5, h * 0.05), (w * 0.5, h * 0.55), (w * 0.3, h * 0.72), (w * 0.17, h * 0.8),
                        (w * 0.17, h * 0.97)], (0, 0, 0), verre, root, segments=12)
    cylinder("Coiffe", w * 0.19, h * 0.18, (0, 0, h * 0.9), m("Or", OR, roughness=0.3, metallic=0.9), root, segments=10)
    box("Etiquette", (w * 0.6, 0.01, h * 0.18), (0, -d * 0.5, h * 0.32), m("Etiquette_creme", CREME), root, bevel=0)


def sunLounger(root, w, h, d):
    """Un transat de pont, en teck et toile blanche."""
    teck = m("Teck", BOIS_CLAIR)
    toile = m("Toile_blanche", BLANC, roughness=0.9)
    box("Chassis", (w, d * 0.75, h * 0.3), (0, d * 0.12, h * 0.15), teck, root, bevel=0.02)
    box("Matelas", (w * 0.92, d * 0.72, 0.08), (0, d * 0.12, h * 0.34), toile, root, bevel=0.03)
    box("Dossier", (w * 0.92, 0.08, d * 0.35), (0, -d * 0.3, h * 0.55), toile, root, bevel=0.03, rotation=(R(-35), 0, 0))


def lifebuoy(root, w, h, d):
    """Une bouée de sauvetage rouge et blanche."""
    for i in range(8):
        a = 2 * math.pi * i / 8
        box("Segment", (w * 0.4, d, h * 0.16), (math.cos(a) * w * 0.38, 0, h / 2 + math.sin(a) * h * 0.38),
            m("Bouee_" + str(i % 2), ROUGE if i % 2 == 0 else BLANC), root, bevel=0.03, rotation=(0, -a + R(90), 0))


def helm(root, w, h, d):
    """La barre du yacht : une roue en bois sur son pupitre."""
    box("Pupitre", (w * 0.8, d * 0.6, h * 0.55), (0, 0, h * 0.275), m("Laque_blanche", BLANC, roughness=0.3), root, bevel=0.04)
    bois = m("Bois_fonce", BOIS_FONCE)
    for i in range(8):
        a = 2 * math.pi * i / 8
        cylinder("Rayon", 0.012, w * 0.42, (math.cos(a) * w * 0.21, -d * 0.4, h * 0.75 + math.sin(a) * w * 0.21), bois, root, segments=5,
                 rotation=(0, -a + R(90), 0))
        ball("Poignee", 0.025, (math.cos(a) * w * 0.47, -d * 0.4, h * 0.75 + math.sin(a) * w * 0.47), bois, root)
    cylinder("Moyeu", 0.05, 0.06, (0, -d * 0.4, h * 0.75), m("Laiton", OR, roughness=0.35, metallic=0.8), root, segments=10,
             rotation=(R(90), 0, 0))


def electronicsBox(root, w, h, d):
    """Un carton de consoles de jeu."""
    cardboardBox(root, w, h, d)
    box("Image", (w * 0.5, 0.01, h * 0.45), (-w * 0.1, -d / 2 - 0.004, h * 0.5), m("Image_console", (0.85, 0.15, 0.2), emission=0.3), root, bevel=0)


# =====================================================================================

# Tailles (largeur, hauteur, profondeur), en mètres, comme mesurées dans Godot.
PROPS = {
    "bookcaseClosedWide": (1.76, 1.74, 0.55), "bookcaseOpen": (0.88, 1.94, 0.55),
    "cabinetTelevision": (1.76, 0.68, 0.55), "chair": (0.44, 1.03, 0.44), "chairDesk": (0.74, 1.34, 0.69),
    "coatRackStanding": (0.6, 1.69, 0.6), "desk": (1.62, 0.85, 0.86), "fence_planks": (3.5, 1.21, 0.34),
    "flower_purpleA": (0.32, 0.48, 0.36), "flower_redA": (0.32, 0.58, 0.36), "flower_yellowA": (0.32, 0.38, 0.36),
    "kitchenCabinet": (0.95, 0.99, 0.99), "kitchenFridgeLarge": (1.14, 2.02, 0.89), "kitchenSink": (0.95, 1.08, 0.99),
    "kitchenStove": (0.95, 0.99, 0.99), "lampRoundFloor": (0.33, 1.89, 0.39), "lampRoundTable": (0.33, 0.69, 0.39),
    "lampSquareCeiling": (0.26, 0.51, 0.26), "lampSquareFloor": (0.26, 1.89, 0.26), "loungeSofa": (2.16, 1.01, 0.9),
    "plant_bushDetailed": (2.11, 1.26, 2.11), "pottedPlant": (0.47, 1.44, 0.53), "rugDoormat": (0.94, 0.02, 0.52),
    "rugRectangle": (3.45, 0.02, 2.02), "rugRound": (2.02, 0.02, 2.02), "tableCloth": (1.85, 0.72, 0.98),
    "tableCoffee": (1.45, 0.51, 0.88), "tree_default": (3.96, 8.97, 3.43), "tree_detailed": (4.45, 7.0, 4.0),
    "tree_fat": (3.96, 6.04, 3.43), "tree_oak": (3.36, 6.44, 3.88), "van": (2.1, 1.89, 3.85),
    "contractBoard": (1.6, 1.1, 0.06), "workbench": (2.0, 0.92, 0.7), "shelf": (1.8, 1.9, 0.45), "trophy": (0.3, 0.42, 0.3),
    "eqShoes": (0.4, 0.14, 0.32), "eqCutters": (0.3, 0.08, 0.7), "eqStraps": (0.3, 0.16, 0.3), "eqDolly": (0.5, 1.1, 0.45), "eqKeys": (0.16, 0.16, 0.06), "eqJammer": (0.3, 0.3, 0.2), "eqSuction": (0.4, 0.2, 0.2),
    "displayCase": (1.4, 0.95, 0.7), "counter": (2.4, 1.0, 0.7), "cashRegister": (0.45, 0.4, 0.4),
    "securityCamera": (0.3, 0.3, 0.5), "securityConsole": (1.6, 1.4, 0.7), "museumBench": (1.8, 0.45, 0.5), "ropePost": (0.3, 0.95, 0.3),
    "securityVan": (2.1, 1.89, 3.85), "alarmPanel": (0.32, 0.42, 0.08), "sirenBox": (0.45, 0.45, 0.22), "policeCar": (1.9, 1.55, 4.3),
    "logoBag": (0.92, 1.1, 0.92), "containerRed": (2.44, 2.59, 6.06), "containerBlue": (2.44, 2.59, 6.06), "containerGreen": (2.44, 2.59, 6.06),
    "containerYellow": (2.44, 2.59, 6.06), "forklift": (1.2, 2.2, 2.4), "forkliftForks": (1.0, 1.0, 1.1), "palletRack": (2.7, 3.0, 1.1),
    "pallet": (1.2, 0.15, 1.0), "woodCrate": (1.0, 1.0, 1.0), "cardboardBox": (0.6, 0.45, 0.5), "bollard": (0.45, 0.6, 0.45),
    "craneHook": (0.6, 0.9, 0.4), "sunLounger": (0.75, 0.7, 1.9), "lifebuoy": (0.7, 0.7, 0.12), "helm": (0.8, 1.2, 0.5), "bedDouble": (1.7, 1.1, 2.2), "nightstand": (0.5, 0.55, 0.42), "wardrobe": (1.6, 2.1, 0.62),
    "dresser": (1.3, 0.9, 0.5), "armchair": (0.9, 0.95, 0.85), "poolTable": (2.3, 0.85, 1.3), "pedestal": (0.6, 1.0, 0.6),
}
LOOT = {
    "piano": (1.6, 1.1, 1.8), "safe": (0.8, 0.8, 0.8), "painting": (1.0, 0.8, 0.08), "vase": (0.4, 0.6, 0.4),
    "jewels": (0.25, 0.14, 0.18), "watch": (0.15, 0.08, 0.15), "console": (0.5, 0.15, 0.4),
    "television": (1.45, 0.95, 0.3), "laptop": (0.5, 0.3, 0.45), "cash": (0.16, 0.05, 0.08), "grandfatherClock": (0.55, 2.0, 0.4), "ring": (0.1, 0.08, 0.1),
    "crown": (0.3, 0.25, 0.3), "phonePallet": (1.2, 1.3, 1.0), "boatMotor": (0.5, 1.3, 0.7), "wineCrate": (0.6, 0.35, 0.4), "watchBox": (0.5, 0.25, 0.35), "electronicsBox": (0.6, 0.45, 0.5), "parrotCage": (0.5, 0.8, 0.5), "aquarium": (1.6, 1.2, 0.6), "champagne": (0.14, 0.45, 0.14), "nitroBottle": (0.25, 0.45, 0.25), "goldMask": (0.3, 0.4, 0.2), "fossilEgg": (0.4, 0.5, 0.4),
    "necklace": (0.3, 0.08, 0.24), "statue": (0.5, 0.75, 0.6), "guitar": (0.42, 1.05, 0.14), "goldBar": (0.2, 0.06, 0.09),
}


def build(name, w, h, d, offset=(0, 0, 0)):
    root = pivot(name)
    globals()[name](root, w, h, d)
    root.location = offset  # Les pièces suivent leur racine.
    return root


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    project = argv[0] if argv else os.getcwd()
    sheet = argv[1] if len(argv) > 1 else ""
    only = argv[2] if len(argv) > 2 else ""

    for folder, table in (("butin_props", PROPS), ("butin_loot", LOOT)):
        for name, (w, h, d) in table.items():
            if only and name != only:
                continue
            reset()
            root = build(name, w, h, d)
            export_glb(root, os.path.join(project, "assets", folder, name + ".glb"))
    print("EXPORT OK")

    if sheet:
        # Planche : tous les modèles alignés (sauf les arbres et la camionnette, trop grands).
        reset()
        x = 0.0
        row = 0
        names = [n for n in list(PROPS) + list(LOOT) if not n.startswith("tree") and n not in ("van", "fence_planks", "rugRectangle")]
        all_sizes = {**PROPS, **LOOT}
        for name in names:
            w, h, d = all_sizes[name]
            if x + w > 9.0:
                x = 0.0
                row += 1
            build(name, w, h, d, (x + w / 2 - 4.5, row * 2.6, 0))
            x += w + 0.35
        box("Sol", (14, 14, 0.05), (0, 4, -0.025), material("Sol", (0.22, 0.18, 0.16)), None, bevel=0)
        preview_setup((0.0, -9.5, 6.5), (0.0, 2.6, 0.6), lens=32)
        render(sheet)
        print("PLANCHE OK")


if __name__ == "__main__":
    main()
