extends CharacterBody3D
## Le chariot élévateur de l'entrepôt : on y monte (E), on conduit (ZQSD), on monte ou
## descend les fourches (Maj / Ctrl), et Espace soulève ou pose la charge devant les fourches.
## Une palette de 300 kg, un coffre-fort ou un piano : il emporte tout, sans se fatiguer.
##
## Seul l'hôte le simule : il lit les commandes du conducteur (player.drive_input), déplace
## le chariot et sa charge, et envoie sa position aux autres dans l'instantané réseau.

const Tuning := preload("res://core/tuning.gd")
const Props := preload("res://levels/props.gd")
const DriverSeat := preload("res://levels/driver_seat.gd")

## Hauteur maximale des fourches (m).
const FORK_MAX := 2.2
## Le siège, et le bout des fourches, dans le repère du chariot (l'avant est -Z).
const SEAT := Vector3(0.0, 0.25, 0.36)
const FORK_BASE := Vector3(0.0, 0.08, -1.33)

var seat := DriverSeat.new()
var fork_height := 0.0
## La charge sur les fourches (un objet de butin), ou null.
var load_item: RigidBody3D = null

var _forks: Node3D
var _speed := 0.0
var _noise_timer := 0.0
# Chez un invité : la dernière position reçue.
var _net_position := Vector3.ZERO
var _net_yaw := 0.0
var _has_net := false
var _driver_id := 0


func _ready() -> void:
	add_to_group(&"forcable")
	add_to_group(&"chariot")
	collision_layer = 1
	collision_mask = 1
	var model := Props.model("butin_props/forklift", 1.0)
	model.rotation_degrees.y = 180.0 # Le modèle regarde vers +Z, le chariot vers -Z.
	add_child(model)
	_forks = Props.model("butin_props/forkliftForks", 1.0)
	_forks.rotation_degrees.y = 180.0
	add_child(_forks)
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 1.2, 1.9)
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(0.0, 0.62, 0.25)
	add_child(col)
	_update_forks()


func seat_position() -> Vector3:
	return to_global(SEAT)


func _fork_point() -> Vector3:
	return to_global(FORK_BASE + Vector3(0.0, fork_height, 0.0))


func _update_forks() -> void:
	# Les fourches glissent le long du mât.
	_forks.position = Vector3(0.0, fork_height + 0.03, FORK_BASE.z)


## Hôte : à chaque image de physique (appelé par la partie, comme les autres « forcables »).
func host_tick(delta: float, players: Array) -> void:
	var previous_driver := seat.driver
	var action := seat.host_update(players, seat_position())
	if seat.driver != previous_driver:
		# Le chariot ne se cogne pas dans son propre conducteur.
		if previous_driver and is_instance_valid(previous_driver):
			remove_collision_exception_with(previous_driver)
		if seat.driver:
			add_collision_exception_with(seat.driver)
	var command := seat.input()
	if action:
		if load_item:
			_set_load(null) # On pose.
		else:
			_set_load(_find_load())
			if load_item:
				Sfx.play_3d_all("impact/impactMetal_light", _fork_point(), -4.0)
	# Les fourches.
	fork_height = clampf(fork_height + command.y * Tuning.FORKLIFT_LIFT_SPEED * delta, 0.0, FORK_MAX)
	_update_forks()
	# Conduite : avancer/reculer, et tourner (même à l'arrêt, comme un vrai chariot).
	var throttle := -command.z
	var target_speed := throttle * (Tuning.FORKLIFT_SPEED if throttle > 0.0 else Tuning.FORKLIFT_SPEED * 0.6)
	_speed = move_toward(_speed, target_speed, 6.0 * delta)
	var turning := -command.x * Tuning.FORKLIFT_TURN * delta
	rotation.y += turning if _speed >= -0.1 else -turning
	velocity.x = -basis.z.x * _speed
	velocity.z = -basis.z.z * _speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	# Le bruit du moteur (et le bip de recul) attire les gardes.
	_noise_timer -= delta
	if absf(_speed) > 0.5 and _noise_timer <= 0.0:
		_noise_timer = 0.6
		NoiseBus.emit_noise(global_position, Tuning.VEHICLE_NOISE)
		if _speed < 0.0:
			Sfx.play_3d_all("ui/tick", global_position + Vector3.UP, 2.0)
	_carry_load()


## La charge suit les fourches (même méthode que quand un joueur porte un objet).
func _carry_load() -> void:
	if load_item == null:
		return
	if not is_instance_valid(load_item) or load_item.get("stowed"):
		_set_load(null)
		return
	var half: float = (load_item.get("_size") as Vector3).y / 2.0
	var target := _fork_point() + Vector3.UP * (half + 0.06)
	var desired := (target - load_item.global_position) * 10.0
	if desired.length() > 9.0:
		desired = desired.normalized() * 9.0
	load_item.linear_velocity = desired
	var yaw_error := wrapf(rotation.y - load_item.call("yaw") + PI, -PI, PI)
	load_item.angular_velocity = Vector3(0.0, clampf(yaw_error * 6.0, -3.0, 3.0), 0.0)
	if load_item.global_position.distance_to(target) > 3.0:
		_set_load(null) # Coincé ou arraché : la charge tombe.


## Change de charge. Le chariot ne se cogne pas dans ce qu'il porte (sinon elle le pousserait).
func _set_load(item: RigidBody3D) -> void:
	if load_item and is_instance_valid(load_item):
		remove_collision_exception_with(load_item)
	load_item = item
	if load_item:
		add_collision_exception_with(load_item)


## L'objet de butin juste devant les fourches (le plus proche).
func _find_load() -> RigidBody3D:
	var best: RigidBody3D = null
	var best_distance := 1.3
	var point := _fork_point()
	for item in get_tree().get_nodes_in_group(&"butin"):
		if item.get("stowed") or not item is RigidBody3D:
			continue
		var offset: Vector3 = item.global_position - point
		var flat := Vector2(offset.x, offset.z).length()
		if flat < best_distance and offset.y > -0.5 and offset.y < 1.6:
			best = item
			best_distance = flat
	return best


func _physics_process(delta: float) -> void:
	var id := seat.driver_id if Net.is_host() else _driver_id
	DriverSeat.seat_local_player(get_tree(), self, id)
	if not Net.is_host() and _has_net:
		var t := minf(1.0, delta * 12.0)
		global_position = global_position.lerp(_net_position, t)
		rotation.y = lerp_angle(rotation.y, _net_yaw, t)
		_update_forks()


func hint_for(p: Node3D) -> String:
	if p.get("vehicle") == self:
		return "Au volant : ZQSD conduire · Maj/Ctrl fourches · Espace prendre/poser · E descendre"
	var id := seat.driver_id if Net.is_host() else _driver_id
	if id == 0 and DriverSeat._flat_distance(p.global_position, seat_position()) <= seat.reach:
		return "E : monter dans le chariot élévateur"
	return ""


func net_state() -> Array:
	return [global_position, rotation.y, fork_height, seat.driver_id]


func net_apply(state: Variant) -> void:
	if not state is Array or (state as Array).size() < 4:
		return
	_net_position = state[0]
	_net_yaw = state[1]
	fork_height = state[2]
	_driver_id = state[3]
	if not _has_net:
		global_position = _net_position
		rotation.y = _net_yaw
	_has_net = true
