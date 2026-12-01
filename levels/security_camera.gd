extends Node3D
## Une caméra de surveillance : elle pivote d'un côté à l'autre, et son cône de vision
## est visible. Si elle voit un joueur un moment, l'alarme sonne et les gardes accourent.
## La console de la salle de sécurité la coupe.
##
## Son mouvement suit l'horloge de la partie (la même chez tous les joueurs) ;
## c'est l'hôte qui décide si elle a repéré quelqu'un.

const Tuning := preload("res://core/tuning.gd")
const Props := preload("res://levels/props.gd")

## Vrai tant que la console de sécurité ne l'a pas coupée.
var active := true
## Direction de base (degrés) et amplitude du balayage de chaque côté.
var base_yaw := 0.0
var sweep := 50.0
## Décalage dans le balayage (pour que les caméras ne bougent pas toutes ensemble).
var phase := 0.0

var _head: Node3D
var _cone: MeshInstance3D
var _cone_material: StandardMaterial3D
var _detect := 0.0
var _cooldown := 0.0


func setup(p_base_yaw: float, p_sweep: float, p_phase: float) -> void:
	base_yaw = p_base_yaw
	sweep = p_sweep
	phase = p_phase


func _ready() -> void:
	add_to_group(&"securite")
	_head = Node3D.new()
	add_child(_head)
	var model := Props.model("butin_props/securityCamera", 1.0)
	model.rotation_degrees.y = 180.0 # Le modèle regarde vers +Z, la caméra vers -Z.
	model.position.y = -0.15
	_head.add_child(model)
	# Le cône de vision : un cône translucide qui part de l'objectif.
	var range_m := Tuning.CAMERA_RANGE
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = range_m * tan(deg_to_rad(Tuning.CAMERA_HALF_ANGLE))
	cone.height = range_m
	cone.radial_segments = 16
	cone.cap_top = false
	cone.cap_bottom = false
	_cone_material = StandardMaterial3D.new()
	_cone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Seulement la face extérieure : un joueur DANS le cône ne voit pas son écran se teinter.
	_cone_material.cull_mode = BaseMaterial3D.CULL_BACK
	# Le cône s'estompe là où il touche les murs et le sol (pas de bord dur).
	_cone_material.proximity_fade_enabled = true
	_cone_material.proximity_fade_distance = 0.6
	_cone_material.albedo_color = Color(1.0, 1.0, 0.6, 0.08)
	cone.material = _cone_material
	_cone = MeshInstance3D.new()
	_cone.mesh = cone
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Le cylindre est vertical : on le couche vers l'avant (-Z), pointe sur l'objectif.
	_cone.rotation_degrees.x = 90.0
	_cone.position = Vector3(0.0, 0.0, -range_m / 2.0)
	_head.add_child(_cone)


func _physics_process(delta: float) -> void:
	# Le balayage suit l'horloge commune de la partie.
	var scene := get_tree().current_scene
	var clock: float = scene.get("elapsed") if scene and scene.get("elapsed") != null else 0.0
	_head.rotation.y = deg_to_rad(base_yaw + sin(clock * Tuning.CAMERA_SWEEP_SPEED + phase) * sweep)
	_head.rotation.x = deg_to_rad(-25.0)
	_cone.visible = active
	if not active:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	var seen := _visible_player()
	var alert := _detect > 0.05 or _cooldown > 0.0
	_cone_material.albedo_color = Color(1.0, 0.2, 0.1, 0.16) if alert else Color(1.0, 1.0, 0.6, 0.08)
	if not Net.is_host():
		_detect = 1.0 if seen else 0.0 # (pour la couleur du cône chez les invités)
		return
	if seen == null or _cooldown > 0.0:
		# La caméra « oublie » lentement : repasser plusieurs fois dans son cône finit par se voir.
		_detect = maxf(0.0, _detect - delta * 0.15)
		return
	var speed := 0.5 if seen.get("crouching") else 1.0
	if Net.has_equipment(seen.get("peer_id"), "brouilleur"):
		speed /= Tuning.JAMMER_FACTOR # Le brouilleur dans la poche : l'image grésille.
	_detect += delta * speed / Tuning.CAMERA_DETECT_TIME
	if _detect >= 1.0:
		_detect = 0.0
		_cooldown = 6.0
		# Repéré : l'alarme sonne (si elle marche), et les gardes accourent vers le joueur.
		var alarm := get_tree().get_first_node_in_group(&"alarme")
		if alarm:
			alarm.call("trigger", "camera")
		NoiseBus.emit_noise(seen.global_position, 1.0)
		Sfx.play_3d_all("ui/error", global_position, 2.0)


func _visible_player() -> Node3D:
	var eye := _head.global_position
	var forward := -_head.global_transform.basis.z
	for p in get_tree().get_nodes_in_group(&"joueurs"):
		if p.get("caught"):
			continue
		var target: Vector3 = p.call("aim_point")
		var to := target - eye
		if to.length() > Tuning.CAMERA_RANGE:
			continue
		if rad_to_deg(forward.angle_to(to)) > Tuning.CAMERA_HALF_ANGLE:
			continue
		var query := PhysicsRayQueryParameters3D.create(eye, target)
		query.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty() and hit["collider"] == p:
			return p
	return null


## Coupée par la console de la salle de sécurité.
func set_active(on: bool) -> void:
	active = on
