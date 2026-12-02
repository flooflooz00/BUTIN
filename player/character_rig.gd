extends Node3D
## Un personnage BUTIN articulé, et ses animations calculées par code.
## Sert au braqueur (tools/blender/braqueur.py) et au garde (tools/blender/garde.py).
##
## Le modèle est fait de pièces articulées : Bassin, Tete, BrasG, BrasD, JambeG, JambeD.
## On les fait tourner nous-mêmes : marche, accroupi, garde assommé, lampe torche,
## et surtout les bras trop longs du braqueur qui s'étirent jusqu'à l'objet porté.
##
## Usages :
## - setup(numéro) : un braqueur entier, vu par les autres joueurs ;
## - setup_first_person(numéro, caméra) : seulement les bras du braqueur, accrochés sous
##   la caméra du joueur et visibles quand il porte un objet ;
## - setup_guard() : un garde.

const Outfits := preload("res://core/outfits.gd")
const ROBBER_PATH := "res://assets/butin_characters/braqueur.glb"
const GUARD_PATH := "res://assets/butin_characters/garde.glb"
## Couleur de chaque joueur (pompon et poignets), dans le même ordre que dans Blender.
const PLAYER_COLORS := [
	Color(0.95, 0.70, 0.05), Color(0.85, 0.12, 0.10), Color(0.10, 0.55, 0.90),
	Color(0.20, 0.75, 0.25), Color(0.60, 0.25, 0.85), Color(0.95, 0.42, 0.08),
]
## Longueur d'un bras de braqueur au repos, de l'épaule au bout du gant (m).
const ARM_LENGTH := 1.0
## Le buste penché en avant quand le personnage est accroupi (radians).
const CROUCH_LEAN := 0.45

var _model: Node3D
var _pelvis: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
## Hauteur du bassin au-dessus du sol (m) : 0,62 pour le braqueur, 0,82 pour le garde.
var _hip_height := 0.62
var _walk_phase := 0.0
var _crouch := 0.0
var _fallen := 0.0
## Vue à la première personne : la caméra sous laquelle les bras sont accrochés.
var _camera: Node3D = null
## Épaisseur des bras (plus fins en vue à la première personne, où ils sont tout près des yeux).
var _arm_thickness := 1.0


## Un braqueur. player_index : numéro du joueur dans la partie (choisit sa couleur).
## outfit : sa tenue [salopette, cagoule] (vide = la tenue de base).
func setup(player_index: int, outfit: Array = []) -> void:
	_load(ROBBER_PATH)
	_hip_height = 0.62
	_recolor(_model, PLAYER_COLORS[player_index % PLAYER_COLORS.size()])
	apply_outfit(outfit)


## Habille le braqueur : couleur de la salopette et de la cagoule (voir core/outfits.gd).
func apply_outfit(outfit: Array) -> void:
	if outfit.size() < 2:
		return
	var colors := {"Salopette": Outfits.salopette(int(outfit[0])), "Cagoule": Outfits.cagoule(int(outfit[1]))}
	var roots: Array = _arms.duplicate()
	if _model:
		roots = [_model]
	for root in roots:
		_tint(root, colors)


func _tint(node: Node, colors: Dictionary) -> void:
	var mesh := node as MeshInstance3D
	if mesh and mesh.mesh:
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i)
			if mat and colors.has(mat.resource_name):
				var tinted := mat.duplicate() as StandardMaterial3D
				tinted.albedo_color = colors[mat.resource_name]
				mesh.set_surface_override_material(i, tinted)
	for child in node.get_children():
		_tint(child, colors)


## Un garde.
func setup_guard() -> void:
	_load(GUARD_PATH)
	_hip_height = 0.82


func _load(path: String) -> void:
	_model = (load(path) as PackedScene).instantiate()
	# Le modèle regarde vers +Z, le personnage vers -Z : on le retourne.
	_model.rotation_degrees.y = 180.0
	add_child(_model)
	_pelvis = _model.find_child("Bassin", true, false)
	_head = _model.find_child("Tete", true, false)
	for arm_name in ["BrasG", "BrasD"]:
		_arms.append(_model.find_child(arm_name, true, false))
	for leg_name in ["JambeG", "JambeD"]:
		_legs.append(_model.find_child(leg_name, true, false))


## Vue à la première personne : on ne garde que les bras, accrochés sous la caméra
## (à hauteur d'épaules), et cachés tant qu'on ne porte rien.
func setup_first_person(player_index: int, camera: Node3D, outfit: Array = []) -> void:
	_camera = camera
	_arm_thickness = 0.7
	var model: Node3D = (load(ROBBER_PATH) as PackedScene).instantiate()
	_recolor(model, PLAYER_COLORS[player_index % PLAYER_COLORS.size()])
	var shoulders := Node3D.new()
	shoulders.name = "Epaules"
	camera.add_child(shoulders)
	for arm_name in ["BrasG", "BrasD"]:
		var arm: Node3D = model.find_child(arm_name, true, false)
		_clear_owner(arm) # Le bras quitte son modèle : il n'en fait plus partie.
		arm.get_parent().remove_child(arm)
		shoulders.add_child(arm)
		# Le bras gauche à gauche de l'écran, un peu sous les yeux et en arrière.
		arm.position = Vector3(-0.3 if arm_name == "BrasG" else 0.3, -0.42, 0.15)
		arm.visible = false
		_no_shadows(arm)
		_arms.append(arm)
	model.free()
	apply_outfit(outfit)


func _clear_owner(node: Node) -> void:
	node.owner = null
	for child in node.get_children():
		_clear_owner(child)


func _no_shadows(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_shadows(child)


## Donne au pompon et aux poignets la couleur du joueur.
func _recolor(node: Node, color: Color) -> void:
	var mesh := node as MeshInstance3D
	if mesh and mesh.mesh:
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i)
			if mat and mat.resource_name.begins_with("Couleur_joueur"):
				var tinted := mat.duplicate() as StandardMaterial3D
				tinted.albedo_color = color
				mesh.set_surface_override_material(i, tinted)
	for child in node.get_children():
		_recolor(child, color)


## Vue à la première personne : les bras apparaissent et s'étirent vers l'objet porté.
func animate_first_person(held: Node3D) -> void:
	var holding := held != null and is_instance_valid(held)
	for i in _arms.size():
		_arms[i].visible = holding
		if holding:
			_reach(_arms[i], held, 1.0 if i == 0 else -1.0)


## Anime le personnage.
## speed : vitesse au sol (m/s). held : l'objet porté, ou null.
## knocked : garde assommé (il tombe à la renverse). torch : garde qui braque sa lampe devant lui.
func animate(delta: float, speed: float, crouching: bool, held: Node3D, knocked := false, torch := false) -> void:
	if _pelvis == null:
		return
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * 5.0)
	_fallen = move_toward(_fallen, 1.0 if knocked else 0.0, delta * (4.0 if knocked else 1.5))
	# Assommé : il bascule en arrière, à plat sur le sol.
	_model.rotation.x = -_fallen * PI / 2.0
	_model.position.y = _fallen * 0.22
	if knocked:
		speed = 0.0

	# Marche : les jambes et les bras se balancent, plus vite quand on court.
	var swing := 0.0
	if speed > 0.3:
		_walk_phase += delta * speed * 2.6
		swing = sin(_walk_phase) * clampf(speed / 4.0, 0.3, 1.0) * 0.6
	else:
		_walk_phase = 0.0
	# Accroupi, façon voleur qui se faufile : le corps descend et se penche en avant,
	# une jambe devant, l'autre derrière (en marchant, elles échangent à petits pas).
	_pelvis.position.y = lerpf(_hip_height, _hip_height - 0.28, _crouch)
	_pelvis.rotation.x = lerpf(0.0, CROUCH_LEAN, _crouch)
	var sneak := sin(_walk_phase) * 0.35 if speed > 0.3 else 0.0
	for i in _legs.size():
		var side := 1.0 if i == 0 else -1.0
		_legs[i].position.y = _pelvis.position.y
		_legs[i].rotation.x = side * swing * (1.0 - _crouch) + _crouch * side * (0.95 + sneak)
	# La tête dodeline un peu en marchant.
	_head.rotation.z = sin(_walk_phase * 0.5) * 0.08 if speed > 0.3 else 0.0

	for i in _arms.size():
		var arm := _arms[i]
		var side := 1.0 if i == 0 else -1.0
		if held and is_instance_valid(held):
			_reach(arm, held, side)
		elif torch and i == 1 and not knocked:
			# Le bras droit tient la lampe torche braquée devant lui.
			arm.rotation = Vector3(-1.35 + swing * 0.15, 0.0, 0.0)
		elif knocked:
			arm.rotation = Vector3(0.0, 0.0, side * 1.2) # Bras en croix.
		else:
			arm.rotation = Vector3(-side * swing, 0.0, 0.0)
			arm.scale = arm.scale.lerp(Vector3.ONE, minf(1.0, delta * 8.0))


## Les bras trop longs s'étirent jusqu'à l'objet porté et l'agrippent de chaque côté.
func _reach(arm: Node3D, held: Node3D, side: float) -> void:
	var parent := arm.get_parent() as Node3D
	# Le côté de l'objet que cette main attrape (à gauche ou à droite du braqueur).
	var right := (_camera if _camera else self as Node3D).global_transform.basis.x
	var grip := held.global_position + right * (-side * 0.25)
	var to_grip := parent.global_transform.affine_inverse() * grip - arm.position
	var distance := to_grip.length()
	if distance < 0.01:
		return
	# Au repos, le bras pend vers le bas (-Y). On le fait pointer vers l'objet.
	var pitch := atan2(-to_grip.z, -to_grip.y)
	var roll := asin(clampf(to_grip.x / distance, -1.0, 1.0))
	arm.rotation = Vector3(pitch, 0.0, roll)
	# Et il s'allonge (ou se raccourcit) pour toucher l'objet : c'est le gag du jeu.
	var stretch := clampf(distance / ARM_LENGTH, 0.7, 2.2)
	arm.scale = Vector3(_arm_thickness, stretch, _arm_thickness)
