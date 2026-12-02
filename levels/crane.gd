extends Node3D
## La grue portique du parc à conteneurs. On la commande depuis son pupitre (E) :
## ZQSD déplace le crochet (dans le sens où l'on regarde), Maj/Ctrl le montent ou le
## descendent, Espace accroche ou décroche ce qui est juste dessous (butin ou conteneur).
##
## Seul l'hôte la simule ; la position du pont, du chariot et du crochet part dans
## l'instantané réseau. Les pieds roulent sur deux rails, hors du parc : rien n'y est solide.

const Tuning := preload("res://core/tuning.gd")
const Props := preload("res://levels/props.gd")
const Surfaces := preload("res://levels/surfaces.gd")
const DriverSeat := preload("res://levels/driver_seat.gd")

const HEIGHT := 11.0
const YELLOW := Color(1.0, 0.72, 0.0)
const DARK := Color(0.08, 0.08, 0.09)

var seat := DriverSeat.new()
## La zone que le crochet peut parcourir (x de min.x à max.x, z de min.y à max.y).
var area := Rect2(0.0, -10.0, 20.0, 16.0)
## Là où se tient le grutier, devant le pupitre.
var console_position := Vector3.ZERO
## Le crochet : x (le pont), z (le chariot sur le pont), et sa hauteur.
var hook := Vector3(10.0, 7.0, 0.0)
## Ce qui pend au crochet, ou null.
var load_body: RigidBody3D = null

var _bridge: Node3D
var _trolley: Node3D
var _hook_model: Node3D
var _cable: MeshInstance3D
var _noise_timer := 0.0
var _driver_id := 0
var _net_hook := Vector3.ZERO
var _has_net := false


## area : zone du crochet ; console : position du pupitre (le grutier se tient devant, côté +Z).
func setup(p_area: Rect2, console: Vector3) -> void:
	area = p_area
	console_position = console + Vector3(0.0, 0.0, 0.9)
	hook = Vector3(area.get_center().x, 7.0, area.get_center().y)
	position = Vector3.ZERO


func _ready() -> void:
	add_to_group(&"forcable")
	var z_rails := [area.position.y - 1.6, area.end.y + 1.6]
	# Les rails au sol.
	for z in z_rails:
		_box(Vector3(area.size.x + 6.0, 0.12, 0.3), Vector3(area.get_center().x, 0.06, z), DARK)
	# Le pont : deux pieds en A de chaque côté, une poutre en haut ; il roule le long de x.
	_bridge = Node3D.new()
	add_child(_bridge)
	for z in z_rails:
		for dx in [-1.2, 1.2]:
			var leg := _box(Vector3(0.45, HEIGHT, 0.45), Vector3(dx, HEIGHT / 2.0, z), YELLOW, _bridge)
			leg.rotation.z = -dx * 0.05
		_box(Vector3(3.2, 0.6, 0.9), Vector3(0.0, 0.3, z), DARK, _bridge) # Le bogie sur le rail
	var span: float = z_rails[1] - z_rails[0]
	for dx in [-0.9, 0.9]:
		_box(Vector3(0.5, 0.9, span + 0.6), Vector3(dx, HEIGHT + 0.45, area.get_center().y), YELLOW, _bridge)
	# Bandes noires et jaunes sur les poutres (le style BUTIN).
	for i in int(span / 2.0):
		_box(Vector3(2.32, 0.92, 0.5), Vector3(0.0, HEIGHT + 0.45, z_rails[0] + 1.0 + i * 2.0), DARK, _bridge).visible = i % 2 == 0
	# La cabine du chariot, qui roule sur la poutre (le long de z).
	_trolley = Node3D.new()
	_bridge.add_child(_trolley)
	_box(Vector3(2.4, 0.8, 1.6), Vector3(0.0, HEIGHT + 1.3, 0.0), Color(0.85, 0.85, 0.82), _trolley)
	_box(Vector3(2.45, 0.2, 1.65), Vector3(0.0, HEIGHT + 1.75, 0.0), DARK, _trolley)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(0.0, HEIGHT - 0.2, 0.0)
	lamp.rotation_degrees.x = -90.0
	lamp.light_color = Color(1.0, 0.9, 0.7)
	lamp.light_energy = 4.0
	lamp.spot_range = HEIGHT + 2.0
	lamp.spot_angle = 22.0
	_trolley.add_child(lamp)
	# Le câble et le crochet.
	_cable = MeshInstance3D.new()
	var cable := CylinderMesh.new()
	cable.top_radius = 0.03
	cable.bottom_radius = 0.03
	cable.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = DARK
	cable.material = mat
	_cable.mesh = cable
	_trolley.add_child(_cable)
	_hook_model = Props.model("butin_props/craneHook", 1.0)
	_trolley.add_child(_hook_model)
	# Le pupitre de commande.
	var desk := StaticBody3D.new()
	desk.position = console_position - Vector3(0.0, 0.0, 0.9)
	add_child(desk)
	_box(Vector3(1.0, 1.1, 0.6), Vector3(0.0, 0.55, 0.0), Color(0.3, 0.32, 0.36), desk)
	var screen := _box(Vector3(0.7, 0.4, 0.05), Vector3(0.0, 1.2, 0.2), Color(0.2, 0.8, 0.4), desk)
	var screen_mat := ((screen.get_child(0) as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
	screen_mat.emission_enabled = true
	screen_mat.emission = Color(0.2, 0.8, 0.4)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.1, 0.6)
	col.shape = shape
	col.position.y = 0.55
	desk.add_child(col)
	var sign := Label3D.new()
	sign.text = "GRUE"
	sign.font_size = 32
	sign.outline_size = 8
	sign.modulate = YELLOW
	sign.position = Vector3(0.0, 1.75, 0.0)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	desk.add_child(sign)
	_update_visuals()


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node = null) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if color == YELLOW or color == DARK:
		Surfaces.apply(mat, "metal", 1.0)
	box.material = mat
	mesh.mesh = box
	holder.add_child(mesh)
	(parent if parent else self).add_child(holder)
	return holder


func _update_visuals() -> void:
	_bridge.position = Vector3(hook.x, 0.0, 0.0)
	_trolley.position = Vector3(0.0, 0.0, hook.z)
	_hook_model.position = Vector3(0.0, hook.y - 0.9, 0.0)
	var length := HEIGHT - hook.y
	_cable.position = Vector3(0.0, hook.y + length / 2.0, 0.0)
	_cable.scale = Vector3(1.0, maxf(length, 0.05), 1.0)


func seat_position() -> Vector3:
	return console_position


## Le point d'accroche (sous le crochet), dans le monde.
func hook_point() -> Vector3:
	return Vector3(hook.x, hook.y - 0.9, hook.z)


## Hôte : à chaque image de physique.
func host_tick(delta: float, players: Array) -> void:
	var action := seat.host_update(players, seat_position())
	var command := seat.input()
	if action:
		if load_body:
			load_body = null
			Sfx.play_3d_all("impact/impactMetal_heavy", hook_point(), -2.0)
		else:
			load_body = _find_load()
			if load_body:
				Sfx.play_3d_all("impact/impactMetal_medium", hook_point(), 0.0)
	# Le crochet bouge dans le sens où regarde le grutier.
	var moving := false
	if seat.driver:
		var flat := seat.driver.global_transform.basis * Vector3(command.x, 0.0, command.z)
		flat.y = 0.0
		if flat.length() > 0.1:
			flat = flat.normalized() * Tuning.CRANE_SPEED * delta
			hook.x = clampf(hook.x + flat.x, area.position.x, area.end.x)
			hook.z = clampf(hook.z + flat.z, area.position.y, area.end.y)
			moving = true
		var lowest := 1.2
		if load_body:
			lowest += _half_height(load_body) * 2.0
		hook.y = clampf(hook.y + command.y * Tuning.CRANE_LIFT_SPEED * delta, lowest, HEIGHT - 1.0)
		moving = moving or absf(command.y) > 0.1
	_keep_load_between_legs()
	_update_visuals()
	_noise_timer -= delta
	if moving and _noise_timer <= 0.0:
		_noise_timer = 0.8
		NoiseBus.emit_noise(hook_point(), Tuning.VEHICLE_NOISE)
	_carry_load()


## Ce qui pend au crochet ne doit pas passer dans les pieds de la grue (sur les rails,
## aux deux bouts de la poutre) : plus la charge est longue, moins le crochet s'en approche.
func _keep_load_between_legs() -> void:
	var reach := 0.0
	if load_body and is_instance_valid(load_body):
		var size: Variant = load_body.get("SIZE") if load_body.get("SIZE") != null else load_body.get("_size")
		if size is Vector3:
			reach = maxf((size as Vector3).x, (size as Vector3).z) / 2.0
	var margin := reach + 0.6 # (0,6 m : le pied lui-même, et un peu d'air)
	var low := maxf(area.position.y, area.position.y - 1.6 + margin)
	var high := minf(area.end.y, area.end.y + 1.6 - margin)
	hook.z = clampf(hook.z, low, maxf(low, high))


func _carry_load() -> void:
	if load_body == null:
		return
	if not is_instance_valid(load_body) or load_body.get("stowed"):
		load_body = null
		return
	var target := hook_point() - Vector3.UP * (_half_height(load_body) + 0.15)
	var desired := (target - load_body.global_position) * 6.0
	if desired.length() > 7.0:
		desired = desired.normalized() * 7.0
	load_body.linear_velocity = desired
	load_body.angular_velocity *= 0.5
	if load_body.global_position.distance_to(target) > 4.0:
		load_body = null # Coincé : il se décroche.


static func _half_height(body: Node) -> float:
	if body.has_method("half_height"):
		return body.call("half_height")
	var size: Variant = body.get("_size")
	return (size as Vector3).y / 2.0 if size is Vector3 else 0.5


## Ce qui est juste sous le crochet : un objet de butin, ou un conteneur.
func _find_load() -> RigidBody3D:
	var best: RigidBody3D = null
	var best_distance := 1.6
	var point := hook_point()
	var candidates := get_tree().get_nodes_in_group(&"butin") + get_tree().get_nodes_in_group(&"conteneur")
	for body in candidates:
		if not body is RigidBody3D or body.get("stowed"):
			continue
		var top: Vector3 = body.global_position + Vector3.UP * _half_height(body)
		var flat := Vector2(top.x - point.x, top.z - point.z).length()
		var below := point.y - top.y
		if flat < best_distance and below > -0.5 and below < 2.0:
			best = body
			best_distance = flat
	return best


func _physics_process(delta: float) -> void:
	var id := seat.driver_id if Net.is_host() else _driver_id
	DriverSeat.seat_local_player(get_tree(), self, id)
	if not Net.is_host() and _has_net:
		hook = hook.lerp(_net_hook, minf(1.0, delta * 12.0))
		_update_visuals()


func hint_for(p: Node3D) -> String:
	if p.get("vehicle") == self:
		return "Grue : ZQSD déplacer le crochet · Maj/Ctrl monter/descendre · Espace accrocher/lâcher · E quitter"
	var id := seat.driver_id if Net.is_host() else _driver_id
	if id == 0 and DriverSeat._flat_distance(p.global_position, seat_position()) <= seat.reach:
		return "E : prendre les commandes de la grue"
	return ""


func net_state() -> Array:
	return [hook, seat.driver_id]


func net_apply(state: Variant) -> void:
	if not state is Array or (state as Array).size() < 2:
		return
	_net_hook = state[0]
	_driver_id = state[1]
	if not _has_net:
		hook = _net_hook
	_has_net = true
