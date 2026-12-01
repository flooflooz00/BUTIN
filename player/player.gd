extends CharacterBody3D
## Un joueur : se déplacer, se baisser, porter, traîner et lancer le butin.
##
## Deux cas :
## - le joueur LOCAL (celui qui joue sur cet ordinateur) : clavier, souris, caméra ;
## - un « pantin » : un autre joueur de la partie, qu'on voit avec un personnage animé
##   et qui suit les positions reçues par le réseau.
##
## Attraper, lâcher et lancer un objet sont des DEMANDES (signaux) : c'est l'hôte qui
## décide et qui déplace l'objet (voir main.gd et loot_item.gd).

const Tuning := preload("res://core/tuning.gd")
const CharacterRig := preload("res://player/character_rig.gd")

signal grab_requested(item: RigidBody3D)
signal release_requested
signal throw_requested

const WALK_SPEED := 4.0
const SPRINT_SPEED := 6.5
const CROUCH_SPEED := 2.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0025
const GRAB_RANGE := 3.0
const HOLD_DISTANCE := 1.8
const THROW_IMPULSE_PER_KG := 8.0
const MAX_THROW_IMPULSE := 60.0
## Taille du joueur (m) debout et baissé, et hauteur de ses yeux.
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.0
const STAND_EYES := 1.6
const CROUCH_EYES := 0.85
## Hauteur (m) où les gardes cherchent le joueur : le haut du torse.
const STAND_TARGET := 1.2
const CROUCH_TARGET := 0.7

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera: Camera3D
var ray: RayCast3D
## L'objet tenu (décidé par l'hôte), ou null.
var held: RigidBody3D = null
## Angle de l'objet tenu par rapport au joueur (un multiple d'un quart de tour).
var held_yaw_offset := 0.0
## Nombre de joueurs qui tiennent le même objet que nous (pour la vitesse de marche).
var carriers := 1
## Le sac : les numéros des petits objets rangés dedans (décidé par l'hôte).
var bag: Array = []
## Vrai quand le joueur est baissé : plus petit, silencieux, et les gardes le repèrent moins vite.
var crouching := false
## Vrai quand un garde l'a attrapé : il devient spectateur.
var caught := false
## Vrai tant que le joueur maintient la touche E (couper l'alarme…).
var interacting := false
## Le véhicule que ce joueur conduit (chariot élévateur, grue), ou null.
## C'est le véhicule qui le décide (l'hôte choisit le conducteur, voir levels/driver_seat.gd).
var vehicle: Node3D = null
## Commandes de conduite : x = gauche/droite, y = monter/descendre, z = avant (-1)/arrière (+1).
var drive_input := Vector3.ZERO
## Espace maintenue en conduisant (prendre ou lâcher une charge).
var drive_action := false
## Secondes pendant lesquelles le joueur, mordu par le chien, avance au ralenti.
var bitten_time := 0.0
## Identifiant réseau du joueur (1 = l'hôte, ou le joueur seul).
var peer_id := 1
var is_local := true
var player_name := ""

var _capsule: CapsuleShape3D
var _collider: CollisionShape3D
var _step_timer := 0.0
var _model_index := 0
# Pantin : le braqueur animé, son pseudo, et la dernière position reçue.
var _model: CharacterRig
# Joueur local : ses propres bras, visibles quand il porte un objet.
var _arms_view: CharacterRig
var _name_label: Label3D
var _net_position := Vector3.ZERO
var _net_yaw := 0.0
var _has_net_state := false
var _last_position := Vector3.ZERO


## À appeler avant d'ajouter le joueur à la scène.
## model_index : numéro du joueur dans la partie (choisit son personnage).
func setup(p_peer_id: int, p_is_local: bool, model_index: int, p_name: String) -> void:
	peer_id = p_peer_id
	is_local = p_is_local
	_model_index = model_index
	player_name = p_name
	name = "Joueur_%d" % peer_id # Nom fixe : le même sur tous les ordinateurs.


func _ready() -> void:
	add_to_group(&"joueurs") # Les caméras et les lasers du musée surveillent ce groupe.
	# Couche 1 = le monde, couche 2 = les vitres : le joueur se cogne aux deux.
	collision_mask = 1 | 2
	_collider = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.35
	_capsule.height = STAND_HEIGHT
	_collider.shape = _capsule
	_collider.position.y = STAND_HEIGHT / 2.0
	add_child(_collider)

	camera = Camera3D.new()
	camera.position.y = STAND_EYES
	camera.fov = 80.0
	camera.current = is_local
	add_child(camera)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -GRAB_RANGE)
	ray.add_exception(self)
	camera.add_child(ray)

	if is_local:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_arms_view = CharacterRig.new()
		add_child(_arms_view)
		_arms_view.setup_first_person(_model_index, camera, Net.outfit_of(peer_id))
	else:
		_build_puppet()
	_last_position = global_position


## Remet la tenue à jour (le joueur vient d'en changer à la penderie).
func refresh_outfit() -> void:
	var outfit := Net.outfit_of(peer_id)
	if _model:
		_model.apply_outfit(outfit)
	if _arms_view:
		_arms_view.apply_outfit(outfit)


func _build_puppet() -> void:
	# Le braqueur BUTIN, avec la couleur de ce joueur (pompon et poignets).
	_model = CharacterRig.new()
	_model.setup(_model_index, Net.outfit_of(peer_id))
	add_child(_model)

	# Pseudo au-dessus de la tête.
	_name_label = Label3D.new()
	_name_label.text = player_name
	_name_label.position.y = 2.25
	_name_label.font_size = 40
	_name_label.outline_size = 10
	_name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name_label.modulate = Color(1.0, 0.85, 0.3)
	add_child(_name_label)


func _unhandled_input(event: InputEvent) -> void:
	if not is_local:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		# Un clic reprend le contrôle de la souris après Échap.
		var click := event as InputEventMouseButton
		if click and click.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return

	var motion := event as InputEventMouseMotion
	if motion:
		var sensitivity := MOUSE_SENSITIVITY * Settings.mouse_sensitivity
		rotate_y(-motion.relative.x * sensitivity)
		camera.rotate_x(-motion.relative.y * sensitivity)
		camera.rotation.x = clampf(camera.rotation.x, -1.4, 1.4)
	if caught or vehicle:
		return
	if event.is_action_pressed("grab"):
		_try_grab()
	elif event.is_action_released("grab"):
		release_requested.emit()
	elif event.is_action_pressed("throw"):
		if held and held.mass <= Tuning.LIFT_LIMIT:
			throw_requested.emit()


func _process(_delta: float) -> void:
	if _arms_view:
		# Nos propres bras : visibles et étirés vers l'objet quand on porte quelque chose.
		_arms_view.animate_first_person(null if caught else held)


func _physics_process(delta: float) -> void:
	if not is_local:
		_follow_network(delta)
		return
	interacting = Input.is_action_pressed("interact") and not caught
	if caught:
		return
	if vehicle and is_instance_valid(vehicle):
		# Au volant : ZQSD conduit, Maj/Ctrl montent/descendent, Espace prend ou lâche.
		var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var lift := (1.0 if Input.is_action_pressed("sprint") else 0.0) - (1.0 if Input.is_action_pressed("crouch") else 0.0)
		drive_input = Vector3(move.x, lift, move.y)
		drive_action = Input.is_action_pressed("jump")
		velocity = Vector3.ZERO
		global_position = vehicle.call("seat_position")
		return
	drive_input = Vector3.ZERO
	drive_action = false
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var speed := WALK_SPEED
	bitten_time = maxf(0.0, bitten_time - delta)
	var step_loudness := 0.25 # Pour les gardes (0 = ils n'entendent rien).
	var step_interval := 0.45 # Secondes entre deux pas.
	var step_volume := -8.0 # Volume du bruit de pas pour le joueur (dB).
	_update_crouch(delta, Input.is_action_pressed("crouch"))
	if crouching:
		speed = CROUCH_SPEED
		step_loudness = 0.0
		step_interval = 0.6
		step_volume = -20.0
	elif Input.is_action_pressed("sprint"):
		speed = SPRINT_SPEED
		step_loudness = 0.6
		step_interval = 0.32
		step_volume = -2.0
	if held and is_instance_valid(held):
		# Plus l'objet est lourd, plus on avance lentement (à plusieurs, on va plus vite).
		var strength := Tuning.STRENGTH * maxi(carriers, 1)
		if held.mass > Tuning.LIFT_LIMIT and Profil.has("diable"):
			strength *= Tuning.DOLLY_STRENGTH
		speed = minf(speed, clampf(strength * 4.0 / held.mass, 0.8, WALK_SPEED))

	if bitten_time > 0.0:
		speed *= Tuning.DOG_BITE_SLOW # Le chien s'accroche au mollet !
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()

	_footsteps(delta, input.length() > 0.1, step_loudness, step_interval, step_volume)


## Le point du joueur que les gardes essaient de voir (plus bas quand il est baissé).
func aim_point() -> Vector3:
	return global_position + Vector3(0.0, CROUCH_TARGET if crouching else STAND_TARGET, 0.0)


## Là où le joueur tient un objet : devant ses yeux.
func hold_target() -> Vector3:
	return camera.global_position - camera.global_transform.basis.z * HOLD_DISTANCE


## Là où se trouvent les yeux du joueur, d'après la dernière position reçue
## (un pantin glisse encore vers elle : l'hôte s'en sert pour vérifier les distances).
func eyes_position() -> Vector3:
	var base := global_position if is_local or not _has_net_state else _net_position
	return base + Vector3(0.0, camera.position.y, 0.0)


## Direction du regard (pour lancer un objet).
func look_direction() -> Vector3:
	return -camera.global_transform.basis.z


func _update_crouch(delta: float, wants_crouch: bool) -> void:
	if wants_crouch:
		crouching = true
	elif crouching and _can_stand_up():
		crouching = false
	var height := CROUCH_HEIGHT if crouching else STAND_HEIGHT
	if _capsule.height != height:
		_capsule.height = height
		_collider.position.y = height / 2.0
	# La caméra descend et remonte en douceur.
	var eyes := CROUCH_EYES if crouching else STAND_EYES
	camera.position.y = lerpf(camera.position.y, eyes, minf(1.0, delta * 10.0))


## Vrai s'il y a la place de se relever (rien au-dessus de la tête).
func _can_stand_up() -> bool:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3 # Un peu plus fin, pour ne pas toucher un mur à côté.
	shape.height = STAND_HEIGHT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis(), global_position + Vector3(0.0, STAND_HEIGHT / 2.0 + 0.05, 0.0))
	var exclude: Array[RID] = [get_rid()]
	if held and is_instance_valid(held):
		exclude.append(held.get_rid())
	query.exclude = exclude
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func get_aimed() -> Object:
	if held:
		return held
	return ray.get_collider() if ray.is_colliding() else null


func _try_grab() -> void:
	ray.force_raycast_update()
	var target := ray.get_collider()
	if target is RigidBody3D and target.has_method("carry"):
		grab_requested.emit(target)


## L'objet tenu change (décidé par l'hôte). Le joueur ne se cogne pas à l'objet qu'il tient.
func set_held(item: RigidBody3D) -> void:
	if item == held:
		return
	if held and is_instance_valid(held):
		remove_collision_exception_with(held)
	held = item
	if held:
		add_collision_exception_with(held)
		# L'objet tournera avec le joueur, calé sur le quart de tour le plus proche :
		# face à une porte, un meuble se présente droit et passe sans se coincer.
		var offset: float = held.call("yaw") - global_rotation.y
		held_yaw_offset = snappedf(offset, PI / 2.0)


## Attrapé par un garde : le joueur devient spectateur (invisible, il ne gêne plus personne).
## Libéré par un coéquipier : il revient dans la partie.
func set_caught(on: bool) -> void:
	caught = on
	if on:
		set_held(null)
		bag.clear() # Le sac est confisqué.
		collision_layer = 0
		collision_mask = 0
		velocity = Vector3.ZERO
	else:
		collision_layer = 1
		collision_mask = 1 | 2
		bitten_time = 0.0
	if _model:
		_model.visible = not on
	if _name_label:
		_name_label.visible = not on


# --- Réseau ------------------------------------------------------------------------

## L'état du joueur local, envoyé aux autres : position, direction, regard, baissé.
func net_state() -> Array:
	return [global_position, rotation.y, camera.rotation.x, crouching, interacting, drive_input, drive_action]


## Pantin : nouvel état reçu par le réseau.
func net_apply(state: Array) -> void:
	_net_position = state[0]
	_net_yaw = state[1]
	camera.rotation.x = state[2]
	crouching = state[3]
	interacting = state[4] if state.size() > 4 else false
	if state.size() > 6:
		drive_input = state[5]
		drive_action = state[6]
	if not _has_net_state:
		global_position = _net_position
		rotation.y = _net_yaw
		_last_position = global_position
	_has_net_state = true


## Pantin : glisse en douceur vers la dernière position reçue, et anime le personnage.
func _follow_network(delta: float) -> void:
	if not _has_net_state:
		return
	var t := minf(1.0, delta * 15.0)
	global_position = global_position.lerp(_net_position, t)
	rotation.y = lerp_angle(rotation.y, _net_yaw, t)
	_update_crouch(delta, crouching)

	var moved := global_position - _last_position
	_last_position = global_position
	var speed := Vector2(moved.x, moved.z).length() / maxf(delta, 0.001)
	if caught:
		return
	# Bruit de pas du pantin (chacun les entend chez soi ; les gardes, eux, ont déjà
	# été prévenus par l'ordinateur de ce joueur).
	var interval := 0.6 if crouching else (0.32 if speed > WALK_SPEED + 0.5 else 0.45)
	var volume := -20.0 if crouching else (-2.0 if speed > WALK_SPEED + 0.5 else -8.0)
	_footsteps(delta, speed > 0.5, 0.0, interval, volume)
	if _model:
		_model.animate(delta, speed, crouching, held)


func _footsteps(delta: float, moving: bool, loudness: float, interval: float, volume_db: float) -> void:
	if not moving or (is_local and not is_on_floor()):
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = interval
		if is_local and Profil.has("chaussures"):
			# Chaussures silencieuses : on s'entend à peine marcher.
			loudness *= Tuning.SHOES_NOISE
			volume_db -= 8.0
		var surface := Sfx.surface_at(get_world_3d(), global_position, [get_rid()])
		Sfx.play_3d("impact/footstep_" + surface, global_position, volume_db)
		if loudness > 0.0:
			NoiseBus.emit_noise(global_position, loudness)
