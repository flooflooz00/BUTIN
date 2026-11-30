extends RefCounted
## Outils pour poser les modèles 3D (assets Kenney, dossier assets/) dans un niveau construit par code.
## Chaque modèle est recentré : son origine est au milieu, posée au sol.

const ASSET_PATH := "res://assets/%s.glb"

## Échelles pour passer des modèles Kenney à des mètres réels.
const FURNITURE_SCALE := 2.2
const NATURE_SCALE := 3.5
const CAR_SCALE := 1.4


## Crée le modèle à l'échelle donnée, centré et posé au sol (son pied est en y = 0).
## La taille finale est rangée dans la métadonnée "size".
static func model(path: String, model_scale: float) -> Node3D:
	var inst := _instantiate(path)
	var box := bounds(inst)
	inst.scale = Vector3.ONE * model_scale
	inst.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * model_scale
	var holder := Node3D.new()
	holder.name = path.get_file()
	holder.add_child(inst)
	holder.set_meta("size", box.size * model_scale)
	return holder


## Modèle agrandi ou réduit pour tenir dans une boîte, et centré sur elle (utile pour le butin).
static func fitted(path: String, size: Vector3) -> Node3D:
	var inst := _instantiate(path)
	var box := bounds(inst)
	var s := minf(size.x / box.size.x, minf(size.y / box.size.y, size.z / box.size.z))
	inst.scale = Vector3.ONE * s
	inst.position = -box.get_center() * s
	var holder := Node3D.new()
	holder.add_child(inst)
	return holder


## Pose un objet de décor. Avec solid = true, il reçoit une collision en boîte
## (collision_scale permet de la rétrécir, par exemple au tronc pour un arbre).
static func place(parent: Node, path: String, pos: Vector3, yaw_degrees: float, model_scale: float,
		solid := true, collision_scale := Vector3.ONE) -> Node3D:
	var visual := model(path, model_scale)
	var root: Node3D
	if solid:
		var body := StaticBody3D.new()
		var size: Vector3 = visual.get_meta("size")
		size *= collision_scale
		var shape := BoxShape3D.new()
		shape.size = size
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position.y = size.y / 2.0
		body.add_child(col)
		root = body
	else:
		root = Node3D.new()
	root.add_child(visual)
	root.position = pos
	root.rotation_degrees.y = yaw_degrees
	parent.add_child(root)
	return root


## Boîte englobante de tous les maillages d'un modèle, dans son propre repère.
static func bounds(node: Node) -> AABB:
	var result := [null]
	_merge_bounds(node, Transform3D.IDENTITY, result)
	return result[0] if result[0] != null else AABB(Vector3.ZERO, Vector3.ONE)


static func _instantiate(path: String) -> Node3D:
	var scene: PackedScene = load(ASSET_PATH % path)
	return scene.instantiate() as Node3D


static func _merge_bounds(node: Node, parent_xf: Transform3D, result: Array) -> void:
	var xf := parent_xf
	if node is Node3D:
		xf = parent_xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var box: AABB = xf * (node as MeshInstance3D).mesh.get_aabb()
		result[0] = box if result[0] == null else (result[0] as AABB).merge(box)
	for child in node.get_children():
		_merge_bounds(child, xf, result)


## Empêche un modèle de faire de l'ombre (utile pour une lampe qui cacherait sa propre lumière).
static func no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		no_shadows(child)
