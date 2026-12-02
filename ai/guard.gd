extends CharacterBody3D
## Garde IA : patrouille, enquête sur les bruits, poursuit les joueurs qu'il voit.
## Un objet lancé assez fort l'assomme pendant quelques secondes.
##
## En multijoueur, seul l'hôte fait réfléchir les gardes. Chez les autres joueurs,
## le garde suit simplement la position et l'état envoyés par l'hôte.
##
## Fonctionne comme une « machine à états » : le garde est toujours dans UN état,
## et chaque état a sa propre fonction dans _physics_process.

const Tuning := preload("res://core/tuning.gd")
## Le garde BUTIN (fait dans Blender par tools/blender/garde.py), animé par code.
const CharacterRig := preload("res://player/character_rig.gd")

signal player_caught(player: Node3D)

## RAISE_ALARM : il court au boîtier pour déclencher l'alarme, avant de poursuivre.
enum State { PATROL, INVESTIGATE, CHASE, KNOCKED_OUT, RAISE_ALARM }

const EYE_HEIGHT := 1.6
## Distance (m) à laquelle on considère un point de passage comme atteint.
const ARRIVE_DISTANCE := 0.3
## Pendant une poursuite, le chemin est recalculé à cet intervalle (s).
const CHASE_REPATH_TIME := 0.3
## Nombre de rayons utilisés pour dessiner le cône de vision au sol.
const CONE_RAYS := 24
## Hauteur des rayons du cône : celle où le garde cherche le joueur (un meuble bas ne coupe pas la vue).
const CONE_RAY_HEIGHT := 1.2

var state: State = State.PATROL
## Tous les joueurs de la partie (le garde surveille chacun d'eux).
var players: Array = []
## L'alarme de la villa (core/alarm.gd), ou null s'il n'y en a pas.
var alarm: Node = null
## Le joueur qu'il poursuit.
var target: Node3D = null
## Points de patrouille, parcourus en aller-retour.
var route: Array[Vector3] = []
## Jauge de soupçon : 0 = rien vu, 1 = alerte.
var suspicion := 0.0

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _route_index := 0
var _route_step := 1
var _path := PackedVector3Array()
var _path_index := 0
var _destination := Vector3.ZERO
var _repath_timer := 0.0
# Anti-blocage : où était le garde il y a un moment, et combien de fois il a bloqué.
var _stuck_timer := 0.0
var _stuck_from := Vector3.ZERO
var _stuck_count := 0
var _state_timer := 0.0
var _last_known_position := Vector3.ZERO
var _step_timer := 0.0
# Chez un invité : dernière position reçue de l'hôte.
var _net_position := Vector3.ZERO
var _net_yaw := 0.0
var _has_net_state := false
var _last_position := Vector3.ZERO

var _visual: Node3D
var _cone_material: StandardMaterial3D
var _cone: MeshInstance3D
var _cone_mesh: ImmediateMesh
var _flashlight: SpotLight3D
var _icon: Label3D
var _rig: CharacterRig


func setup(p_route: Array[Vector3], p_players: Array) -> void:
	route = p_route
	players = p_players


func _ready() -> void:
	add_to_group(&"gardes") # Les lasers les laissent passer (ils ont leur badge).
	_build_body()
	NoiseBus.noise_made.connect(_on_noise)
	if route.size() > 0:
		_go_to(route[0])


# --- Construction du garde -------------------------------------------------------

func _build_body() -> void:
	collision_mask = 1 | 2 # Le garde se cogne au monde et aux vitres.
	var col := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	col.shape = capsule
	col.position.y = 0.9
	add_child(col)

	# Le personnage animé. Le modèle regarde vers +Z, le garde vers -Z : on le retourne.
	_rig = CharacterRig.new()
	_rig.setup_guard()
	add_child(_rig)

	# Lampe torche et cône de vision, rangés ensemble pour les cacher quand il est assommé.
	_visual = Node3D.new()
	add_child(_visual)

	# Lampe torche.
	_flashlight = SpotLight3D.new()
	_flashlight.position = Vector3(0.0, EYE_HEIGHT, -0.35)
	_flashlight.spot_range = Tuning.GUARD_VISION_RANGE
	_flashlight.spot_angle = Tuning.GUARD_VISION_HALF_ANGLE * 0.6
	_flashlight.light_energy = 3.0
	_flashlight.light_color = Color(1.0, 0.97, 0.85)
	_flashlight.shadow_enabled = true
	_visual.add_child(_flashlight)

	# Cône de vision visible (demandé par le GDD) : un éventail coloré dessiné au sol,
	# coupé par les murs. Il est redessiné à chaque image dans _draw_cone().
	_cone_material = StandardMaterial3D.new()
	_cone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cone_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cone_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cone_mesh = ImmediateMesh.new()
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(_cone)

	# « ? » ou « ! » au-dessus de la tête.
	_icon = Label3D.new()
	_icon.position.y = 2.5 # Au-dessus de la casquette.
	_icon.font_size = 96
	_icon.outline_size = 16
	_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(_icon)

	_update_look()


# --- Boucle principale -----------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not Net.is_host():
		_follow_network(delta)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0

	match state:
		State.PATROL:
			_process_patrol(delta)
		State.INVESTIGATE:
			_process_investigate(delta)
		State.CHASE:
			_process_chase(delta)
		State.KNOCKED_OUT:
			_process_knocked_out(delta)
		State.RAISE_ALARM:
			_process_raise_alarm(delta)

	move_and_slide()
	_footsteps(delta)
	_update_look()


func _process_patrol(delta: float) -> void:
	_watch_for_player(delta)
	if state != State.PATROL:
		return
	var arrived := _follow_path(Tuning.GUARD_WALK_SPEED, delta)
	if not arrived and _is_stuck(delta):
		# Coincé (contre un meuble, sur un pont qui tangue…) : on recalcule le chemin ;
		# s'il bloque encore, on laisse tomber ce point et on file au suivant.
		_stuck_count += 1
		if _stuck_count < 2:
			_go_to(_destination)
		else:
			arrived = true
	if arrived and route.size() > 0:
		_stuck_count = 0
		# Point atteint : on passe au suivant, en faisant demi-tour au bout de la route.
		if route.size() > 1:
			if _route_index + _route_step < 0 or _route_index + _route_step >= route.size():
				_route_step = -_route_step
			_route_index += _route_step
		_go_to(route[_route_index])


func _process_investigate(delta: float) -> void:
	_watch_for_player(delta)
	if state != State.INVESTIGATE:
		return
	if not _follow_path(Tuning.GUARD_INVESTIGATE_SPEED, delta):
		return
	# Arrivé sur place : il regarde autour de lui, puis retourne à sa patrouille.
	_state_timer += delta
	rotate_y(delta * 1.5)
	if _state_timer >= Tuning.GUARD_INVESTIGATE_TIME:
		_start_patrol()


func _process_chase(delta: float) -> void:
	if target == null or not is_instance_valid(target) or target.get("caught"):
		# Il vient d'attraper (ou de perdre) ce joueur : y en a-t-il un autre en vue ?
		target = _visible_player()
		if target == null:
			_start_investigate(_last_known_position)
			return
	if _can_see(target):
		_last_known_position = target.global_position
		_state_timer = 0.0
	else:
		_state_timer += delta
		if _state_timer >= Tuning.GUARD_LOSE_SIGHT_TIME:
			# Il l'a perdu de vue : il va voir le dernier endroit où il l'a vu.
			_start_investigate(_last_known_position)
			return

	_repath_timer -= delta
	if _repath_timer <= 0.0:
		_repath_timer = CHASE_REPATH_TIME
		_go_to(_last_known_position)
	_follow_path(Tuning.GUARD_RUN_SPEED, delta)
	_catch_players_in_reach()


## Il court au boîtier d'alarme. Une fois devant, il appuie, puis il poursuit le joueur.
## L'assommer en route empêche l'alarme de sonner !
func _process_raise_alarm(delta: float) -> void:
	if alarm == null or not alarm.call("can_be_raised"):
		# Alarme coupée (ou elle sonne déjà) : il poursuit directement.
		_start_chase(target, false)
		return
	var spot: Vector3 = alarm.call("guard_spot")
	var gap := spot - global_position
	gap.y = 0.0
	if gap.length() <= Tuning.GUARD_ALARM_REACH or _follow_path(Tuning.GUARD_RUN_SPEED, delta):
		alarm.call("trigger", "garde")
		_start_chase(target, false)
		return
	_catch_players_in_reach()


## Il attrape tous les joueurs à portée de main, pas seulement celui qu'il poursuit.
func _catch_players_in_reach() -> void:
	for player in players:
		if not is_instance_valid(player) or player.get("caught"):
			continue
		var flat: Vector3 = player.global_position - global_position
		flat.y = 0.0
		if flat.length() <= Tuning.GUARD_CATCH_DISTANCE:
			player_caught.emit(player)


func _process_knocked_out(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_state_timer += delta
	if _state_timer >= Tuning.GUARD_KO_TIME:
		# Il se relève, sonné, et regarde autour de lui.
		_start_investigate(global_position)


# --- Changements d'état ----------------------------------------------------------

func _start_patrol() -> void:
	state = State.PATROL
	suspicion = 0.0
	if route.size() > 0:
		_go_to(route[_route_index])


func _start_investigate(point: Vector3) -> void:
	if state == State.PATROL:
		Sfx.play_3d_all("ui/question", global_position + Vector3.UP * 2.0, -4.0) # « Hein ? »
	state = State.INVESTIGATE
	_state_timer = 0.0
	_go_to(point)


## Il t'a repéré : il court d'abord déclencher l'alarme (si elle marche encore), puis il poursuit.
func _start_alert(player: Node3D) -> void:
	if alarm and alarm.call("can_be_raised"):
		Sfx.play_3d_all("ui/error", global_position + Vector3.UP * 2.0, 2.0) # Alerte : il t'a vu !
		state = State.RAISE_ALARM
		target = player
		suspicion = 1.0
		_last_known_position = player.global_position
		_go_to(alarm.call("guard_spot"))
	else:
		_start_chase(player)


func _start_chase(player: Node3D, with_sound := true) -> void:
	if with_sound:
		Sfx.play_3d_all("ui/error", global_position + Vector3.UP * 2.0, 2.0) # Alerte : il t'a vu !
	state = State.CHASE
	if player == null or not is_instance_valid(player):
		player = _visible_player()
	target = player
	if target == null:
		_start_investigate(_last_known_position)
		return
	suspicion = 1.0
	_state_timer = 0.0
	_repath_timer = 0.0
	_last_known_position = player.global_position


func is_chasing() -> bool:
	return state == State.CHASE or state == State.RAISE_ALARM


func is_raising_alarm() -> bool:
	return state == State.RAISE_ALARM


## Appelé par un objet de butin qui heurte le garde.
func take_hit(momentum: float) -> void:
	if state == State.KNOCKED_OUT:
		return
	if momentum < Tuning.GUARD_KO_MOMENTUM:
		return
	state = State.KNOCKED_OUT
	_state_timer = 0.0
	suspicion = 0.0
	_path = PackedVector3Array()
	Sfx.play_3d_all("impact/impactPunch_heavy", global_position + Vector3.UP * 1.5, 2.0)


func _on_noise(noise_position: Vector3, loudness: float) -> void:
	if state == State.KNOCKED_OUT or state == State.CHASE or state == State.RAISE_ALARM:
		return
	if global_position.distance_to(noise_position) <= Tuning.GUARD_HEARING_RANGE * loudness:
		_start_investigate(noise_position)


# --- Vision ------------------------------------------------------------------------

## Fait monter la jauge de soupçon quand un joueur est visible, et la fait redescendre sinon.
func _watch_for_player(delta: float) -> void:
	var player := _visible_player()
	if player:
		var distance := global_position.distance_to(player.global_position)
		# De près, on repère 3 fois plus vite qu'au bout du champ de vision.
		var speed := lerpf(3.0, 1.0, distance / Tuning.GUARD_VISION_RANGE)
		if player.get("crouching"):
			speed *= 0.5
		suspicion += delta * speed / Tuning.GUARD_DETECT_TIME
		if suspicion >= 1.0:
			_start_alert(player)
		elif suspicion >= 0.5 and state == State.PATROL:
			# Il a cru voir quelque chose : il s'approche pour vérifier.
			_start_investigate(player.global_position)
	else:
		suspicion = maxf(0.0, suspicion - delta * 0.3)


## Le joueur visible le plus proche, ou null si le garde ne voit personne.
func _visible_player() -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for player in players:
		if not is_instance_valid(player) or player.get("caught") or not _can_see(player):
			continue
		var distance := global_position.distance_to(player.global_position)
		if distance < best_distance:
			best = player
			best_distance = distance
	return best


func _can_see(player: Node3D) -> bool:
	if player == null:
		return false
	var eye := global_position + Vector3(0.0, EYE_HEIGHT, 0.0)
	var target := player.global_position + Vector3(0.0, 1.2, 0.0)
	if player.has_method("aim_point"):
		target = player.call("aim_point") # Plus bas quand le joueur est baissé.
	var to_player := target - eye
	if to_player.length() > Tuning.GUARD_VISION_RANGE:
		return false

	# Le joueur est-il dans le cône ? On compare les directions vues du dessus.
	var forward := -global_transform.basis.z
	forward.y = 0.0
	var flat := to_player
	flat.y = 0.0
	if flat.length() > 0.5 and rad_to_deg(forward.angle_to(flat)) > Tuning.GUARD_VISION_HALF_ANGLE:
		return false

	# Un mur ou un meuble est-il entre les deux ?
	var query := PhysicsRayQueryParameters3D.create(eye, target)
	var exclude: Array[RID] = [get_rid()]
	var held: Variant = player.get("held")
	if held is RigidBody3D and is_instance_valid(held):
		exclude.append((held as RigidBody3D).get_rid()) # L'objet porté ne sert pas de bouclier.
	query.exclude = exclude
	query.collision_mask = 1 # Couche 1 seulement : les vitres (couche 2) ne cachent rien.
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit["collider"] == player


# --- Déplacement -------------------------------------------------------------------

## Demande au système de navigation un chemin jusqu'au point (il contourne les murs).
func _go_to(point: Vector3) -> void:
	_destination = point
	var map := get_world_3d().navigation_map
	_path = NavigationServer3D.map_get_path(map, global_position, point, true)
	_path_index = 0


## Vrai si le garde veut avancer mais n'a presque pas bougé depuis 2 secondes.
func _is_stuck(delta: float) -> bool:
	_stuck_timer += delta
	if _stuck_timer < Tuning.GUARD_STUCK_TIME:
		return false
	_stuck_timer = 0.0
	var moved := Vector2(global_position.x - _stuck_from.x, global_position.z - _stuck_from.z).length()
	_stuck_from = global_position
	return moved < 0.3


## Avance le long du chemin. Renvoie true une fois arrivé.
func _follow_path(speed: float, delta: float) -> bool:
	if _path.is_empty():
		velocity.x = 0.0
		velocity.z = 0.0
		# La navigation n'est pas prête à la toute première image : on réessaie.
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
	var target_yaw := atan2(-direction.x, -direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 8.0))


# --- Affichage ---------------------------------------------------------------------

func _update_look() -> void:
	var knocked := state == State.KNOCKED_OUT
	# Le personnage marche, court, tombe s'il est assommé, et braque sa lampe
	# devant lui quand il cherche quelqu'un.
	var speed := Vector2(velocity.x, velocity.z).length()
	_rig.animate(get_physics_process_delta_time(), speed, false, null, knocked, state != State.PATROL)
	_icon.position.y = 0.9 if knocked else 2.5 # Allongé, les « zzz » sont au ras du sol.
	_cone.visible = not knocked
	_flashlight.visible = not knocked
	if not knocked:
		_draw_cone()
	match state:
		State.PATROL:
			_cone_material.albedo_color = Color(1.0, 1.0, 0.6, 0.18 + 0.25 * suspicion)
			_icon.text = "?" if suspicion > 0.05 else ""
			_icon.modulate = Color(1.0, 0.9, 0.3)
		State.INVESTIGATE:
			_cone_material.albedo_color = Color(1.0, 0.6, 0.15, 0.3 + 0.15 * suspicion)
			_icon.text = "?"
			_icon.modulate = Color(1.0, 0.6, 0.15)
		State.CHASE:
			_cone_material.albedo_color = Color(1.0, 0.15, 0.1, 0.45)
			_icon.text = "!"
			_icon.modulate = Color(1.0, 0.2, 0.15)
		State.RAISE_ALARM:
			_cone_material.albedo_color = Color(1.0, 0.15, 0.1, 0.45)
			_icon.text = "!!"
			_icon.modulate = Color(1.0, 0.2, 0.15)
		State.KNOCKED_OUT:
			_icon.text = "zzz"
			_icon.modulate = Color(0.7, 0.8, 1.0)


## Dessine l'éventail de vision au sol : chaque rayon s'arrête au premier mur rencontré.
func _draw_cone() -> void:
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0.0, CONE_RAY_HEIGHT, 0.0)
	var half := deg_to_rad(Tuning.GUARD_VISION_HALF_ANGLE)
	var exclude: Array[RID] = [get_rid()]
	for player in players:
		if is_instance_valid(player):
			exclude.append(player.get_rid()) # Les joueurs ne coupent pas le cône.
	var floor_y := 0.05 # Juste au-dessus du sol, pour ne pas clignoter avec lui.

	var points: Array[Vector3] = []
	for i in CONE_RAYS:
		var angle := lerpf(-half, half, float(i) / float(CONE_RAYS - 1))
		var local_dir := Vector3(-sin(angle), 0.0, -cos(angle)) # -Z = devant le garde
		var world_dir := global_transform.basis * local_dir
		var query := PhysicsRayQueryParameters3D.create(origin, origin + world_dir * Tuning.GUARD_VISION_RANGE)
		query.exclude = exclude
		query.collision_mask = 1 # Le cône passe à travers les vitres, comme le regard.
		var hit := space.intersect_ray(query)
		var distance := Tuning.GUARD_VISION_RANGE
		if not hit.is_empty():
			distance = origin.distance_to(hit["position"])
		points.append(Vector3(local_dir.x * distance, floor_y, local_dir.z * distance))

	_cone_mesh.clear_surfaces()
	_cone_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _cone_material)
	for i in CONE_RAYS - 1:
		_cone_mesh.surface_add_vertex(Vector3(0.0, floor_y, 0.0))
		_cone_mesh.surface_add_vertex(points[i])
		_cone_mesh.surface_add_vertex(points[i + 1])
	_cone_mesh.surface_end()


## Bruit de pas du garde : on l'entend arriver (plus vite et plus fort quand il court).
func _footsteps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.2 or not is_on_floor():
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		var running := speed > Tuning.GUARD_INVESTIGATE_SPEED + 0.1
		_step_timer = 0.3 if running else 0.55
		var surface := Sfx.surface_at(get_world_3d(), global_position, [get_rid()])
		Sfx.play_3d("impact/footstep_" + surface, global_position, -3.0 if running else -9.0)


# --- Réseau ------------------------------------------------------------------------

## L'état du garde envoyé par l'hôte : position, direction, état, soupçon.
func net_state() -> Array:
	return [global_position, rotation.y, state, suspicion]


## Chez un invité : nouvel état reçu de l'hôte.
func net_apply(net: Array) -> void:
	_net_position = net[0]
	_net_yaw = net[1]
	var new_state: State = net[2]
	state = new_state
	suspicion = net[3]
	if not _has_net_state:
		global_position = _net_position
		rotation.y = _net_yaw
		_last_position = global_position
	_has_net_state = true


## Chez un invité : le garde glisse vers la position reçue, et s'anime selon sa vitesse.
func _follow_network(delta: float) -> void:
	if not _has_net_state:
		return
	var t := minf(1.0, delta * 15.0)
	global_position = global_position.lerp(_net_position, t)
	rotation.y = lerp_angle(rotation.y, _net_yaw, t)
	# La vitesse sert aux animations et aux bruits de pas.
	velocity = (global_position - _last_position) / maxf(delta, 0.001)
	_last_position = global_position
	_footsteps_puppet(delta)
	_update_look()


func _footsteps_puppet(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if speed < 0.2:
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		var running := speed > Tuning.GUARD_INVESTIGATE_SPEED + 0.1
		_step_timer = 0.3 if running else 0.55
		var surface := Sfx.surface_at(get_world_3d(), global_position, [get_rid()])
		Sfx.play_3d("impact/footstep_" + surface, global_position, -3.0 if running else -9.0)
