extends Node3D
## Le braqueur BUTIN vu par les autres joueurs : le modèle 3D (fait dans Blender par
## tools/blender/braqueur.py) et ses animations, calculées par code.
##
## Le modèle est fait de pièces articulées : Bassin, Tete, BrasG, BrasD, JambeG, JambeD.
## On les fait tourner nous-mêmes : marche, accroupi, et surtout les bras trop longs
## qui s'étirent jusqu'à l'objet porté.

const MODEL_PATH := "res://assets/butin_characters/braqueur.glb"
## Couleur de chaque joueur (pompon et poignets), dans le même ordre que dans Blender.
const PLAYER_COLORS := [
	Color(0.95, 0.70, 0.05), Color(0.85, 0.12, 0.10), Color(0.10, 0.55, 0.90),
	Color(0.20, 0.75, 0.25), Color(0.60, 0.25, 0.85), Color(0.95, 0.42, 0.08),
]
## Longueur d'un bras au repos, de l'épaule au bout du gant (m).
const ARM_LENGTH := 1.0
## Hauteur du bassin au-dessus du sol (m).
const HIP_HEIGHT := 0.62

var _pelvis: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _walk_phase := 0.0
var _crouch := 0.0


## player_index : numéro du joueur dans la partie (choisit sa couleur).
func setup(player_index: int) -> void:
	var model: Node3D = (load(MODEL_PATH) as PackedScene).instantiate()
	# Le modèle regarde vers +Z, le joueur vers -Z : on le retourne.
	model.rotation_degrees.y = 180.0
	add_child(model)
	_pelvis = model.find_child("Bassin", true, false)
	_head = model.find_child("Tete", true, false)
	for arm_name in ["BrasG", "BrasD"]:
		_arms.append(model.find_child(arm_name, true, false))
	for leg_name in ["JambeG", "JambeD"]:
		_legs.append(model.find_child(leg_name, true, false))
	_recolor(model, PLAYER_COLORS[player_index % PLAYER_COLORS.size()])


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


## Anime le braqueur. speed : vitesse au sol (m/s). held : l'objet porté, ou null.
func animate(delta: float, speed: float, crouching: bool, held: Node3D) -> void:
	if _pelvis == null:
		return
	_crouch = move_toward(_crouch, 1.0 if crouching else 0.0, delta * 5.0)

	# Marche : les jambes et les bras se balancent, plus vite quand on court.
	var swing := 0.0
	if speed > 0.3:
		_walk_phase += delta * speed * 2.6
		swing = sin(_walk_phase) * clampf(speed / 4.0, 0.3, 1.0) * 0.6
	else:
		_walk_phase = 0.0
	# Accroupi : le corps descend, les jambes partent vers l'avant.
	_pelvis.position.y = lerpf(HIP_HEIGHT, HIP_HEIGHT - 0.3, _crouch)
	_pelvis.rotation.x = lerpf(0.0, 0.25, _crouch)
	for i in _legs.size():
		var side := 1.0 if i == 0 else -1.0
		_legs[i].position.y = _pelvis.position.y
		_legs[i].rotation.x = side * swing * (1.0 - _crouch) - 1.1 * _crouch
	# La tête dodeline un peu en marchant.
	_head.rotation.z = sin(_walk_phase * 0.5) * 0.08 if speed > 0.3 else 0.0

	for i in _arms.size():
		var arm := _arms[i]
		var side := 1.0 if i == 0 else -1.0
		if held and is_instance_valid(held):
			_reach(arm, held, side)
		else:
			arm.rotation = Vector3(-side * swing, 0.0, 0.0)
			arm.scale = arm.scale.lerp(Vector3.ONE, minf(1.0, delta * 8.0))


## Les bras trop longs s'étirent jusqu'à l'objet porté et l'agrippent de chaque côté.
func _reach(arm: Node3D, held: Node3D, side: float) -> void:
	var parent := arm.get_parent() as Node3D
	# Le côté de l'objet que cette main attrape (à gauche ou à droite du braqueur).
	var grip := held.global_position + global_transform.basis.x * (-side * 0.25)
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
	arm.scale = Vector3(1.0, stretch, 1.0)
