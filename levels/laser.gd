extends Node3D
## Un rayon laser tendu entre deux poteaux (dans un passage du musée).
## Le traverser (un joueur, ou un objet qu'on porte) déclenche l'alarme.
## Certains sont bas (on saute par-dessus), d'autres à mi-hauteur (on passe accroupi),
## d'autres clignotent (on attend le bon moment). La console de sécurité les coupe.

const Tuning := preload("res://core/tuning.gd")

var active := true
## Clignotement : période (s) et décalage ; période 0 = toujours allumé.
var blink_period := 0.0
var blink_offset := 0.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _beam: MeshInstance3D
var _cooldown := 0.0


## from, to : les deux extrémités du rayon (dans le repère de la carte).
func setup(from: Vector3, to: Vector3, p_blink_period := 0.0, p_blink_offset := 0.0) -> void:
	_from = from
	_to = to
	blink_period = p_blink_period
	blink_offset = p_blink_offset


func _ready() -> void:
	add_to_group(&"securite")
	var length := _from.distance_to(_to)
	var beam := CylinderMesh.new()
	beam.top_radius = 0.015
	beam.bottom_radius = 0.015
	beam.height = length
	beam.radial_segments = 6
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.1, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.1, 0.1)
	mat.emission_energy_multiplier = 3.0
	beam.material = mat
	_beam = MeshInstance3D.new()
	_beam.mesh = beam
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_beam.global_position = (_from + _to) / 2.0
	# Le cylindre est vertical : on l'oriente le long du rayon.
	var direction := (_to - _from).normalized()
	_beam.global_basis = Basis(Quaternion(Vector3.UP, direction))
	# Les petits boîtiers aux deux bouts.
	for end in [_from, _to]:
		var emitter := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.12, 0.12, 0.12)
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.12, 0.12, 0.14)
		box.material = dark
		emitter.mesh = box
		add_child(emitter)
		emitter.global_position = end


func is_on() -> bool:
	if not active:
		return false
	if blink_period <= 0.0:
		return true
	var scene := get_tree().current_scene
	var clock: float = scene.get("elapsed") if scene and scene.get("elapsed") != null else 0.0
	return fmod(clock + blink_offset, blink_period) < blink_period * 0.55


func _physics_process(delta: float) -> void:
	var on := is_on()
	_beam.visible = on
	if not on or not Net.is_host():
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown > 0.0:
		return
	# Quelque chose coupe le rayon ? (les gardes, eux, ont leur badge : ils passent)
	# Le rayon démarre un peu après les boîtiers : collé au mur, il toucherait le mur lui-même.
	var inset := (_to - _from).normalized() * 0.1
	var query := PhysicsRayQueryParameters3D.create(_from + inset, _to - inset)
	query.collision_mask = 1
	var exclude: Array[RID] = []
	for guard in get_tree().get_nodes_in_group(&"gardes"):
		exclude.append((guard as CollisionObject3D).get_rid())
	query.exclude = exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var body: Object = hit["collider"]
	if not ((body as Node).is_in_group(&"joueurs") or (body as Node).is_in_group(&"butin")):
		return
	_cooldown = 5.0
	var alarm := get_tree().get_first_node_in_group(&"alarme")
	if alarm:
		alarm.call("trigger", "laser")
	NoiseBus.emit_noise(hit["position"], 1.0)
	Sfx.play_3d_all("ui/error", hit["position"], 2.0)


func set_active(on: bool) -> void:
	active = on
