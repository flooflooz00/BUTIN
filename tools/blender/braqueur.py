# Construit le braqueur BUTIN dans Blender, l'exporte pour Godot, et fait un rendu d'aperçu.
#
# Usage (sans ouvrir Blender) :
#   blender.exe --background --factory-startup --python tools/blender/braqueur.py -- <dossier_du_projet> [image_apercu.png]
#
# Le personnage est fait de pièces articulées (pas de squelette) : chaque partie a son pivot
# (Bassin, Tete, BrasG, BrasD, JambeG, JambeD). Godot les fait bouger par code, ce qui permet
# par exemple de tendre les bras vers l'objet porté.
# Le personnage regarde vers -Y dans Blender (vers +Z une fois dans Godot).
# Sa gauche est donc du côté +X.
#
# Contenu 100 % original (CC0, voir CREDITS.md).

import math
import os
import sys

import bpy
import bmesh
from mathutils import Vector

# --- Palette BUTIN -----------------------------------------------------------------
JAUNE = (1.0, 0.68, 0.0)       # Salopette : la couleur signature du jeu
NOIR = (0.025, 0.025, 0.03)      # Cagoule et pull
PEAU = (0.85, 0.52, 0.36)
BLANC = (0.92, 0.92, 0.90)
GANTS = (0.10, 0.10, 0.12)
BOTTES = (0.12, 0.07, 0.04)
SAC = (0.78, 0.66, 0.45)
# Couleur propre à chaque joueur (pompon et gants), pour se reconnaître de loin.
COULEURS_JOUEURS = [
    (0.95, 0.70, 0.05),  # jaune
    (0.85, 0.12, 0.10),  # rouge
    (0.10, 0.55, 0.90),  # bleu
    (0.20, 0.75, 0.25),  # vert
    (0.60, 0.25, 0.85),  # violet
    (0.95, 0.42, 0.08),  # orange
]

# --- Proportions (mètres) : jambes courtes, grosse tête, bras trop longs --------------
HANCHES = 0.62
EPAULES = 1.16
COU = 1.24
LONGUEUR_BRAS = 0.80

_materials = {}


def material(name, color):
    if name in _materials:
        return _materials[name]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.75
    mat.diffuse_color = (*color, 1.0)
    _materials[name] = mat
    return mat


def pivot(name, location, parent=None):
    """Un point d'articulation vide : ses enfants tournent autour de lui."""
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_size = 0.08
    bpy.context.collection.objects.link(empty)
    empty.location = location
    if parent:
        _attach(empty, parent)
    return empty


def _attach(obj, parent):
    bpy.context.view_layer.update()
    world = obj.matrix_world.copy()
    obj.parent = parent
    obj.matrix_world = world


def _finish(obj, mat, parent, bevel):
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    if bevel > 0:
        mod = obj.modifiers.new("Arrondi", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    if parent:
        _attach(obj, parent)
    return obj


def box(name, size, location, mat, parent=None, bevel=0.025):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    return _finish(obj, mat, parent, min(bevel, min(size) * 0.3))


def cylinder(name, radius, depth, location, mat, parent=None, segments=8, bevel=0.02):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=radius, radius2=radius, depth=depth)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    return _finish(obj, mat, parent, bevel)


def ball(name, radius, location, mat, parent=None, subdivisions=1):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = location
    return _finish(obj, mat, parent, 0.0)


def dollar(name, location, mat, parent):
    """Le « $ » imprimé sur le sac de butin."""
    curve = bpy.data.curves.new(name, "FONT")
    curve.body = "$"
    curve.size = 0.32
    curve.extrude = 0.012
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (math.radians(90), 0, math.radians(180))  # face vers l'arrière (+Y)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj.select_set(False)
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    _attach(obj, parent)
    return obj


def build(prefix="", offset=(0.0, 0.0, 0.0), player=0):
    """Construit un braqueur. prefix : pour avoir plusieurs braqueurs dans la même scène."""
    p = prefix
    ox, oy, oz = offset
    jaune = material("Salopette", JAUNE)
    noir = material("Cagoule", NOIR)
    peau = material("Peau", PEAU)
    blanc = material("Yeux", BLANC)
    bottes = material("Bottes", BOTTES)
    sac = material("Sac", SAC)
    accent = material("Couleur_joueur_%d" % player, COULEURS_JOUEURS[player % len(COULEURS_JOUEURS)])

    root = pivot(p + "Braqueur", (ox, oy, oz))
    bassin = pivot(p + "Bassin", (ox, oy, oz + HANCHES), root)

    # Corps : pull noir, salopette jaune par-dessus.
    box(p + "Pull", (0.54, 0.34, 0.64), (ox, oy, oz + 0.93), noir, bassin)
    box(p + "Salopette", (0.58, 0.38, 0.40), (ox, oy, oz + 0.79), jaune, bassin)
    box(p + "Bavette", (0.38, 0.05, 0.26), (ox, oy - 0.18, oz + 1.06), jaune, bassin, bevel=0.012)
    for side in (-1, 1):
        x = ox + side * 0.15
        box(p + "Bretelle_avant%d" % side, (0.07, 0.03, 0.17), (x, oy - 0.18, oz + 1.17), jaune, bassin, bevel=0.008)
        box(p + "Bretelle_dos%d" % side, (0.07, 0.03, 0.40), (x, oy + 0.18, oz + 1.04), jaune, bassin, bevel=0.008)
        box(p + "Bretelle_epaule%d" % side, (0.07, 0.38, 0.03), (x, oy, oz + 1.255), jaune, bassin, bevel=0.008)
        box(p + "Bouton%d" % side, (0.05, 0.02, 0.05), (x, oy - 0.21, oz + 1.15), noir, bassin, bevel=0.01)
    box(p + "Poche", (0.18, 0.02, 0.10), (ox, oy - 0.215, oz + 1.02), noir, bassin, bevel=0.006)

    # Sac de butin sur le dos, avec son « $ ».
    box(p + "Sac", (0.44, 0.24, 0.44), (ox, oy + 0.31, oz + 0.98), sac, bassin, bevel=0.08)
    box(p + "Noeud", (0.14, 0.10, 0.10), (ox, oy + 0.31, oz + 1.24), sac, bassin, bevel=0.03)
    dollar(p + "Dollar", (ox, oy + 0.44, oz + 0.98), noir, bassin)

    # Tête : grosse cagoule noire, ouverture des yeux et de la bouche, pompon.
    tete = pivot(p + "Tete", (ox, oy, oz + COU), bassin)
    box(p + "Cagoule", (0.52, 0.48, 0.52), (ox, oy, oz + COU + 0.27), noir, tete, bevel=0.13)
    box(p + "Ouverture_yeux", (0.40, 0.04, 0.14), (ox, oy - 0.235, oz + COU + 0.31), peau, tete, bevel=0.03)
    box(p + "Ouverture_bouche", (0.14, 0.04, 0.06), (ox, oy - 0.235, oz + COU + 0.13), peau, tete, bevel=0.02)
    for side in (-1, 1):
        box(p + "Oeil%d" % side, (0.12, 0.02, 0.10), (ox + side * 0.095, oy - 0.26, oz + COU + 0.31), blanc, tete, bevel=0.015)
        # Les pupilles louchent un peu vers le milieu : l'air pas très malin.
        box(p + "Pupille%d" % side, (0.05, 0.012, 0.06), (ox + side * 0.072, oy - 0.272, oz + COU + 0.30), noir, tete, bevel=0.0)
    box(p + "Bourrelet", (0.52, 0.48, 0.06), (ox, oy, oz + COU + 0.02), noir, tete, bevel=0.02)
    ball(p + "Pompon", 0.12, (ox, oy, oz + COU + 0.58), accent, tete, subdivisions=2)

    # Bras trop longs : les mains pendent sous les genoux.
    for name, side in (("BrasG", 1), ("BrasD", -1)):
        x = ox + side * 0.34
        epaule = pivot(p + name, (x, oy, oz + EPAULES), bassin)
        ball(p + name + "_epaule", 0.10, (x, oy, oz + EPAULES), noir, epaule)
        cylinder(p + name + "_manche", 0.065, LONGUEUR_BRAS, (x, oy, oz + EPAULES - LONGUEUR_BRAS / 2), noir, epaule)
        box(p + name + "_poignet", (0.16, 0.16, 0.06), (x, oy, oz + EPAULES - LONGUEUR_BRAS + 0.01), accent, epaule, bevel=0.02)
        # Gros gants de cartoon.
        box(p + name + "_main", (0.19, 0.19, 0.21), (x, oy, oz + EPAULES - LONGUEUR_BRAS - 0.11), material("Gants", GANTS), epaule, bevel=0.06)

    # Jambes courtes et grosses bottes.
    for name, side in (("JambeG", 1), ("JambeD", -1)):
        x = ox + side * 0.15
        hanche = pivot(p + name, (x, oy, oz + HANCHES), root)
        box(p + name + "_jambe", (0.22, 0.24, 0.50), (x, oy, oz + HANCHES - 0.25), jaune, hanche)
        box(p + name + "_botte", (0.26, 0.38, 0.16), (x, oy - 0.06, oz + 0.08), bottes, hanche, bevel=0.06)
    return root


def hierarchy(root):
    objs = [root]
    for child in root.children_recursive:
        objs.append(child)
    return objs


def export_glb(root, path):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in hierarchy(root):
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_cameras=False, export_lights=False)
    bpy.ops.object.select_all(action="DESELECT")


def pose(prefix, pose_name):
    o = bpy.data.objects
    if pose_name == "porte":  # bras tendus vers l'avant, comme pour porter un objet
        for arm in ("BrasG", "BrasD"):
            o[prefix + arm].rotation_euler = (math.radians(-70), 0, 0)
        o[prefix + "Tete"].rotation_euler = (math.radians(8), 0, 0)
    elif pose_name == "marche":
        o[prefix + "BrasG"].rotation_euler = (math.radians(28), 0, 0)
        o[prefix + "BrasD"].rotation_euler = (math.radians(-28), 0, 0)
        o[prefix + "JambeG"].rotation_euler = (math.radians(-25), 0, 0)
        o[prefix + "JambeD"].rotation_euler = (math.radians(25), 0, 0)
        o[prefix + "Tete"].rotation_euler = (0, 0, math.radians(-12))


def render_preview(path):
    scene = bpy.context.scene
    # Sol et décor simples, pour juger le personnage.
    box("Sol", (8.0, 8.0, 0.1), (0, 0, -0.05), material("Sol", (0.30, 0.16, 0.08)), None, bevel=0.0)
    box("Fond", (8.0, 0.1, 4.0), (0, 2.2, 2.0), material("Mur", (0.55, 0.45, 0.38)), None, bevel=0.0)
    box("Caisse", (0.62, 0.45, 0.42), (-1.25, -0.95, 0.80), material("Butin", (0.75, 0.15, 0.12)), None, bevel=0.03)

    cam_data = bpy.data.cameras.new("Camera")
    cam_data.lens = 42
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = (1.7, -5.2, 1.75)
    target = Vector((0.0, 0.0, 0.85))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    sun_data = bpy.data.lights.new("Soleil", "SUN")
    sun_data.energy = 3.0
    sun = bpy.data.objects.new("Soleil", sun_data)
    bpy.context.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))
    fill_data = bpy.data.lights.new("Lampe", "POINT")
    fill_data.energy = 300.0
    fill_data.color = (1.0, 0.8, 0.55)
    fill = bpy.data.objects.new("Lampe", fill_data)
    bpy.context.collection.objects.link(fill)
    fill.location = (-2.0, -2.5, 2.5)

    world = bpy.data.worlds.new("Nuit")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.04, 0.05, 0.12, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 1.0
    scene.world = world

    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else engines[0]
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    project = argv[0] if argv else os.getcwd()
    preview = argv[1] if len(argv) > 1 else ""

    # Scène vide.
    bpy.ops.wm.read_factory_settings(use_empty=True)

    # Le modèle du jeu, exporté pour Godot.
    root = build()
    out_dir = os.path.join(project, "assets", "butin_characters")
    os.makedirs(out_dir, exist_ok=True)
    out = os.path.join(out_dir, "braqueur.glb")
    export_glb(root, out)
    print("EXPORT OK", out)

    if preview:
        # Aperçu : trois braqueurs, trois couleurs de joueur, trois poses.
        build("B_", (-1.25, 0.0, 0.0), player=1)
        pose("B_", "porte")
        build("C_", (1.25, 0.2, 0.0), player=2)
        pose("C_", "marche")
        render_preview(preview)
        print("APERCU OK", preview)


if __name__ == "__main__":
    main()
