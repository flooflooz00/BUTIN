extends CharacterBody3D
## Le chien de garde : il se promène dans le jardin, voit large et flaire de près.
## Quand il repère un joueur, il aboie (les gardes l'entendent) et lui court après :
## il va plus vite qu'un joueur qui sprinte, et mord les mollets (le joueur est ralenti).
## On ne l'assomme pas : on lui lance un objet, et il va le renifler un moment.
##
## Comme les gardes : seul l'hôte le fait réfléchir ; chez les autres joueurs, il suit
## la position et l'état envoyés par l'hôte (et aboie chez chacun).

const Tuning := preload("res://core/tuning.gd")

## Il vient de mordre un joueur (hôte).
signal bit(player: Node3D)

enum State { ROAM, ALERT, DISTRACTED, BITE }

const MODEL_PATH := "res://assets/butin_characters/chien.glb"
const EYE_HEIGHT := 0.65
const ARRIVE_DISTANCE := 0.4
const REPATH_TIME := 0.3

var state: State = State.ROAM
## Tous les joueurs de la partie.
var players: Array = []
## Les points du jardin entre lesquels il se promène.
var roam_points: Array[Vector3] = []
## Le joueur qu'il poursuit.
var target: Node3D = null
## Jauge de repérage, de 0 à 1.
var suspicion := 0.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _path := PackedVector3Array()
var _path_index := 0
var _destination := Vector3.ZERO
var _repath_timer := 0.0
var _state_timer := 0.0
var _scan_timer := 0.0
var _bark_timer := 0.0
var _distraction: Node3D = null
var _last_known := Vector3.ZERO
# Apparence et animation.
var _model: Node3D
var _head: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _phase := 0.0
var _bark_jerk := 0.0
# Aboiement calculé par le jeu (pas de fichier audio).
var _voice: AudioStreamPlayer3D
var _voice_playback: AudioStreamGeneratorPlayback
# Chez un invité : dernière position reçue de l'hôte.
var _net_position := Vector3.ZERO
var _net_yaw := 0.0
var _has_net_state := false
var _last_position := Vector3.ZERO


func setup(p_roam_points: Array[Vector3], p_players: Array) -> void:
	roam_points = p_roam_points
	players = p_players


func _ready() -> void:
	collision_mask = 1 | 2
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 0.8
	col.shape = capsule
	col.position.y = 0.4
	add_child(col)

	_model = (load(MODEL_PATH) as PackedScene).instantiate()
	_model.rotation_degrees.y = 180.0 # Le modèle regarde vers +Z, le chien vers -Z.
	add_child(_model)
	_head = _model.find_child("Tete", true, false)
	_tail = _model.find_child("Queue", true, false)
	for leg_name in ["PatteAVG", "PatteAVD", "PatteARG", "PatteARD"]:
		_legs.append(_model.find_child(leg_name, true, false))

	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.6
	_voice = AudioStreamPlayer3D.new()
	_voice.stream = generator
	_voice.unit_size = 6.0
	_voice.max_distance = 45.0
	_voice.position.y = 0.6
	add_child(_voice)

	if roam_points.size() > 0:
		_go_to(roam_points[0])
	_last_position = global_position


func _physics_process(delta: float) -> void:
	if not Net.is_host():
		_follow_network(delta)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	_scan_timer -= delta
	if _scan_timer <= 0.0 and state != State.DISTRACTED:
		_scan_timer = 0.25
		_look_for_thrown_loot()
	match state:
		State.ROAM:
			_process_roam(delta)
		State.ALERT:
			_process_alert(delta)
		State.DISTRACTED:
			_process_distracted(delta)
		State.BITE:
			_process_bite(delta)
	move_and_slide()
	_animate(delta)
	_bark_if_needed(delta)


# --- États ---------------------------------------------------------------------------

func _process_roam(delta: float) -> void:
	_watch(delta)
	if state != State.ROAM:
		return
	if _follow_path(Tuning.DOG_WALK_SPEED, delta) and not roam_points.is_empty():
		# Arrivé : il repart vers un autre point du jardin, au hasard.
		_go_to(roam_points[randi() % roam_points.size()])


func _process_alert(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.get("caught"):
		_start_roam()
		return
	if _senses(target) > 0.0:
		_last_known = target.global_position
		_state_timer = 0.0
	else:
		_state_timer += delta
		if _state_timer >= Tuning.DOG_LOSE_TIME:
			_start_roam()
			return
	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = REPATH_TIME
		_go_to(_last_known)
	_follow_path(Tuning.DOG_RUN_SPEED, delta)
	var flat: Vector3 = target.global_position - global_position
	flat.y = 0.0
	if flat.length() <= Tuning.DOG_BITE_DISTANCE:
		# Il mord le mollet, puis lâche et aboie sur place un moment avant de recommencer.
		state = State.BITE
		_state_timer = 0.0
		velocity.x = 0.0
		velocity.z = 0.0
		Sfx.play_3d_all("impact/impactSoft_heavy", global_position + Vector3.UP * 0.5, 2.0)
		bit.emit(target)


func _process_bite(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	if target and is_instance_valid(target):
		_face((target.global_position - global_position).normalized(), delta)
	_state_timer += delta
	if _state_timer >= Tuning.DOG_BITE_PAUSE:
		state = State.ALERT
		_state_timer = 0.0


func _process_distracted(delta: float) -> void:
	_state_timer += delta
	if _distraction and is_instance_valid(_distraction) and not _distraction.get("stowed"):
		var gap := _distraction.global_position - global_position
		gap.y = 0.0
		if gap.length() > 0.9:
			_repath_timer -= delta
			if _repath_timer <= 0.0:
				_repath_timer = REPATH_TIME
				_go_to(_distraction.global_position)
			_follow_path(Tuning.DOG_RUN_SPEED * 0.8, delta)
		else:
			velocity.x = 0.0
			velocity.z = 0.0
	if _state_timer >= Tuning.DOG_DISTRACT_TIME:
		_start_roam()


func _start_roam() -> void:
	state = State.ROAM
	target = null
	suspicion = 0.0
	if not roam_points.is_empty():
		_go_to(roam_points[randi() % roam_points.size()])


func _start_alert(player: Node3D) -> void:
	state = State.ALERT
	target = player
	suspicion = 1.0
	_state_timer = 0.0
	_repath_timer = 0.0
	_last_known = player.global_position
	_bark_timer = 0.0


## Un objet lancé (qui vole vite, près de lui) attire son attention : il va le renifler.
func _look_for_thrown_loot() -> void:
	for item in get_tree().get_nodes_in_group(&"butin"):
		var body := item as RigidBody3D
		if body == null or body.freeze or body.get("stowed"):
			continue
		if body.linear_velocity.length() < 3.0:
			continue
		if body.global_position.distance_to(global_position) > Tuning.DOG_DISTRACT_RANGE:
			continue
		if _is_held(body):
			continue
		state = State.DISTRACTED
		_distraction = body
		_state_timer = 0.0
		target = null
		suspicion = 0.0
		return


func _is_held(body: Node) -> bool:
	for p in players:
		if is_instance_valid(p) and p.get("held") == body:
			return true
	return false


## Appelé par un objet qui le heurte : on ne frappe pas les chiens, il va juste renifler l'objet.
func take_hit(_momentum: float) -> void:
	pass


# --- Sens ------------------------------------------------------------------------------

## Fait monter la jauge quand il voit ou sent un joueur.
func _watch(delta: float) -> void:
	var best: Node3D = null
	var best_strength := 0.0
	for p in players:
		if not is_instance_valid(p) or p.get("caught"):
			continue
		var strength := _senses(p)
		if strength > best_strength:
			best = p
			best_strength = strength
	if best:
		suspicion += delta * best_strength / Tuning.DOG_DETECT_TIME
		if suspicion >= 1.0:
			_start_alert(best)
	else:
		suspicion = maxf(0.0, suspicion - delta * 0.5)


## 0 = il ne perçoit pas ce joueur ; plus c'est grand, plus vite il le repère.
func _senses(p: Node3D) -> float:
	var flat := p.global_position - global_position
	flat.y = 0.0
	if absf(p.global_position.y - global_position.y) > 2.0:
		return 0.0 # Pas au même étage.
	# Le flair : tout près, il le sent, même caché.
	if flat.length() <= Tuning.DOG_SMELL_RANGE:
		return 2.0
	if flat.length() > Tuning.DOG_VISION_RANGE:
		return 0.0
	var forward := -global_transform.basis.z
	forward.y = 0.0
	if rad_to_deg(forward.angle_to(flat)) > Tuning.DOG_VISION_HALF_ANGLE:
		return 0.0
	var eye := global_position + Vector3(0.0, EYE_HEIGHT, 0.0)
	var aim: Vector3 = p.call("aim_point") if p.has_method("aim_point") else p.global_position + Vector3.UP
	var query := PhysicsRayQueryParameters3D.create(eye, aim)
	var exclude: Array[RID] = [get_rid()]
	var held: Variant = p.get("held")
	if held is RigidBody3D and is_instance_valid(held):
		exclude.append((held as RigidBody3D).get_rid())
	query.exclude = exclude
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit["collider"] != p:
		return 0.0
	var strength := lerpf(2.0, 0.8, flat.length() / Tuning.DOG_VISION_RANGE)
	if p.get("crouching"):
		strength *= 0.5
	return strength


# --- Déplacement -------------------------------------------------------------------

func _go_to(point: Vector3) -> void:
	_destination = point
	_path = NavigationServer3D.map_get_path(get_world_3d().navigation_map, global_position, point, true)
	_path_index = 0


## Avance le long du chemin. Renvoie true une fois arrivé.
func _follow_path(speed: float, delta: float) -> bool:
	if _path.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		var gap := _destination - global_position
		gap.y = 0.0
		if gap.length() <= ARRIVE_DISTANCE:
			return true
		_repath_timer -= delta
		if _repath_timer <= 0.0:
			_repath_timer = 0.5
			_go_to(_destination)
		return false
	while _path_index < _path.size():
		var to_next := _path[_path_index] - global_position
		to_next.y = 0.0
		if to_next.length() > ARRIVE_DISTANCE:
			var direction := to_next.normalized()
			velocity.x = direction.x * speed
			velocity.z = direction.z * speed
			_face(direction, delta)
			return false
		_path_index += 1
	velocity.x = 0.0
	velocity.z = 0.0
	return true


func _face(direction: Vector3, delta: float) -> void:
	if direction.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), minf(1.0, delta * 10.0))


# --- Aboiements --------------------------------------------------------------------

## En alerte, il aboie toutes les secondes : chaque aboiement est un bruit pour les gardes.
func _bark_if_needed(delta: float) -> void:
	if state != State.ALERT and state != State.BITE:
		return
	_bark_timer -= delta
	if _bark_timer <= 0.0:
		_bark_timer = 0.9
		_bark()
		if Net.is_host():
			NoiseBus.emit_noise(global_position, Tuning.DOG_BARK_NOISE)


## « Ouaf ! » : un son court calculé par le jeu (la hauteur chute, avec un peu de souffle).
func _bark() -> void:
	_bark_jerk = 1.0
	if not _voice.playing:
		_voice.play()
		_voice_playback = _voice.get_stream_playback() as AudioStreamGeneratorPlayback
	if _voice_playback == null:
		return
	var rate := 22050.0
	var count := int(rate * 0.16)
	if _voice_playback.get_frames_available() < count:
		return
	var phase := 0.0
	var pitch_start := randf_range(380.0, 440.0)
	for i in count:
		var t := float(i) / count
		var pitch := lerpf(pitch_start, pitch_start * 0.55, t)
		phase = fmod(phase + pitch / rate, 1.0)
		var saw := phase * 2.0 - 1.0
		var envelope := minf(1.0, t * 25.0) * pow(1.0 - t, 1.6)
		var sample := (saw * 0.6 + randf_range(-1.0, 1.0) * 0.25) * envelope * 0.5
		_voice_playback.push_frame(Vector2(sample, sample))


# --- Animation -----------------------------------------------------------------------

func _animate(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed > 0.2:
		_phase += delta * speed * 4.0
	var swing := sin(_phase) * clampf(speed / 3.0, 0.0, 1.0) * 0.7
	# Pattes en diagonale : avant gauche avec arrière droite.
	for i in _legs.size():
		var sign_leg := 1.0 if i == 0 or i == 3 else -1.0
		_legs[i].rotation.x = swing * sign_leg
	# La queue remue, très vite quand il est excité.
	var wag_speed := 18.0 if state != State.ROAM else 6.0
	_tail.rotation.y = sin(Time.get_ticks_msec() / 1000.0 * wag_speed) * 0.5
	# Il relève la tête en aboyant, et la baisse pour renifler.
	_bark_jerk = move_toward(_bark_jerk, 0.0, delta * 5.0)
	var sniff := 0.5 if state == State.DISTRACTED and speed < 0.2 else 0.0
	_head.rotation.x = -_bark_jerk * 0.4 + sniff + sin(_phase * 2.0) * 0.05


# --- Réseau --------------------------------------------------------------------------

func net_state() -> Array:
	return [global_position, rotation.y, state]


func net_apply(net: Array) -> void:
	_net_position = net[0]
	_net_yaw = net[1]
	state = net[2]
	if not _has_net_state:
		global_position = _net_position
		rotation.y = _net_yaw
		_last_position = global_position
	_has_net_state = true


func _follow_network(delta: float) -> void:
	if not _has_net_state:
		return
	var t := minf(1.0, delta * 15.0)
	global_position = global_position.lerp(_net_position, t)
	rotation.y = lerp_angle(rotation.y, _net_yaw, t)
	velocity = (global_position - _last_position) / maxf(delta, 0.001)
	_last_position = global_position
	_animate(delta)
	_bark_if_needed(delta)
