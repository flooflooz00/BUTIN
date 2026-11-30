# Outils communs aux scripts Blender de BUTIN : palette, formes de base, export pour Godot.
#
# Le style BUTIN : des formes simples et trapues, aux arêtes arrondies, en couleurs franches.
# Tous les modèles regardent vers -Y dans Blender (vers +Z une fois dans Godot) et ont
# leurs pieds en z = 0.
#
# Contenu 100 % original (CC0, voir CREDITS.md).

import math
import os

import bpy
import bmesh
from mathutils import Vector

# --- Palette BUTIN -----------------------------------------------------------------
JAUNE = (1.0, 0.68, 0.0)          # La couleur signature du jeu
NOIR = (0.025, 0.025, 0.03)
BLANC = (0.92, 0.92, 0.90)
CREME = (0.93, 0.86, 0.70)
PEAU = (0.85, 0.52, 0.36)
BOIS_CLAIR = (0.78, 0.52, 0.30)
BOIS_FONCE = (0.36, 0.19, 0.09)
ROUGE = (0.78, 0.16, 0.12)
BORDEAUX = (0.45, 0.07, 0.09)
VERT_SAPIN = (0.08, 0.38, 0.25)
VERT_FEUILLE = (0.30, 0.62, 0.20)
VERT_CLAIR = (0.52, 0.78, 0.28)
BLEU_CANARD = (0.06, 0.36, 0.45)
BLEU_NUIT = (0.08, 0.11, 0.25)
BLEU_CIEL = (0.55, 0.75, 0.95)
MOUTARDE = (0.88, 0.62, 0.10)
GRIS = (0.45, 0.46, 0.48)
GRIS_FONCE = (0.16, 0.16, 0.18)
INOX = (0.72, 0.74, 0.78)
OR = (1.0, 0.76, 0.18)
TERRE_CUITE = (0.72, 0.33, 0.18)
LUMIERE = (1.0, 0.82, 0.55)

_materials = {}


def material(name, color, roughness=0.75, metallic=0.0, emission=0.0):
    """Un matériau de couleur unie. emission > 0 : il brille (lampes, écrans)."""
    key = (name, color, roughness, metallic, emission)
    if key in _materials:
        return _materials[key]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if emission > 0:
        bsdf.inputs["Emission Color"].default_value = (*color, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission
    mat.diffuse_color = (*color, 1.0)
    _materials[key] = mat
    return mat


def reset():
    """Scène vide."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _materials.clear()


def pivot(name, location=(0, 0, 0), parent=None):
    """Un point vide : sert de racine à un modèle, ou d'articulation."""
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_size = 0.08
    bpy.context.collection.objects.link(empty)
    empty.location = location
    if parent:
        attach(empty, parent)
    return empty


def attach(obj, parent):
    bpy.context.view_layer.update()
    world = obj.matrix_world.copy()
    obj.parent = parent
    obj.matrix_world = world


def _finish(obj, mat, parent, bevel, rotation=None):
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    if rotation:
        obj.rotation_euler = rotation
    if bevel > 0:
        mod = obj.modifiers.new("Arrondi", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        mod.limit_method = "ANGLE"
    if parent:
        attach(obj, parent)
    return obj


def _new(name, build_fn):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    build_fn(bm)
    bm.to_mesh(mesh)
    bm.free()
    return bpy.data.objects.new(name, mesh)


def box(name, size, location, mat, parent=None, bevel=0.025, rotation=None):
    """Boîte aux arêtes arrondies. size = (largeur x, profondeur y, hauteur z)."""
    def build(bm):
        bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            v.co.x *= size[0]
            v.co.y *= size[1]
            v.co.z *= size[2]
    obj = _new(name, build)
    obj.location = location
    return _finish(obj, mat, parent, min(bevel, min(size) * 0.3), rotation)


def cylinder(name, radius, depth, location, mat, parent=None, segments=10, bevel=0.015, radius_top=None, rotation=None):
    """Cylindre vertical (ou cône si radius_top est donné)."""
    top = radius if radius_top is None else radius_top
    def build(bm):
        bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=radius, radius2=top, depth=depth)
    obj = _new(name, build)
    obj.location = location
    return _finish(obj, mat, parent, min(bevel, min(radius, max(top, 0.001)) * 0.4, depth * 0.3), rotation)


def ball(name, radius, location, mat, parent=None, subdivisions=1, scale=(1, 1, 1)):
    """Boule à facettes (style low-poly)."""
    def build(bm):
        bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius)
        for v in bm.verts:
            v.co.x *= scale[0]
            v.co.y *= scale[1]
            v.co.z *= scale[2]
    obj = _new(name, build)
    obj.location = location
    return _finish(obj, mat, parent, 0.0)


def lathe(name, profile, location, mat, parent=None, segments=12):
    """Objet tourné, comme sur un tour de potier : profile = [(rayon, hauteur), …] de bas en haut."""
    def build(bm):
        rings = []
        for radius, z in profile:
            ring = []
            for i in range(segments):
                a = 2 * math.pi * i / segments
                ring.append(bm.verts.new((radius * math.cos(a), radius * math.sin(a), z)))
            rings.append(ring)
        for r in range(len(rings) - 1):
            for i in range(segments):
                j = (i + 1) % segments
                bm.faces.new((rings[r][i], rings[r][j], rings[r + 1][j], rings[r + 1][i]))
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    obj = _new(name, build)
    obj.location = location
    return _finish(obj, mat, parent, 0.0)


def text(name, body, size, location, mat, parent=None, rotation=(math.radians(90), 0, 0), extrude=0.01):
    """Texte en relief (enseignes, « $ »…). Par défaut, lisible depuis l'avant (-Y)."""
    curve = bpy.data.curves.new(name, "FONT")
    curve.body = body
    curve.size = size
    curve.extrude = extrude
    curve.align_x = "CENTER"
    curve.align_y = "CENTER"
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = rotation
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj.select_set(False)
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    if parent:
        attach(obj, parent)
    return obj


def hierarchy(root):
    return [root] + list(root.children_recursive)


def export_glb(root, path):
    """Exporte un modèle (sa racine et tout ce qui est accroché dessous) pour Godot."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in hierarchy(root):
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True,
                              export_apply=True, export_yup=True, export_cameras=False, export_lights=False)
    bpy.ops.object.select_all(action="DESELECT")


def preview_setup(camera_location, target, lens=40, background=(0.04, 0.05, 0.12)):
    """Caméra, lumières et fond pour un rendu d'aperçu."""
    scene = bpy.context.scene
    cam_data = bpy.data.cameras.new("Camera")
    cam_data.lens = lens
    cam = bpy.data.objects.new("Camera", cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = camera_location
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam

    sun_data = bpy.data.lights.new("Soleil", "SUN")
    sun_data.energy = 3.0
    sun = bpy.data.objects.new("Soleil", sun_data)
    bpy.context.collection.objects.link(sun)
    sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(-35))

    world = bpy.data.worlds.new("Fond")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (*background, 1.0)
    scene.world = world

    engines = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    scene.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in engines else engines[0]
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    return cam


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
