extends CharacterBody3D
## Joueur à la première personne : se déplacer, porter, traîner et lancer le butin.

const Tuning := preload("res://core/tuning.gd")

const WALK_SPEED := 4.0
const SPRINT_SPEED := 6.5
const CROUCH_SPEED := 2.0
const JUMP_VELOCITY := 4.5
const MOUSE_SENSITIVITY := 0.0025
const GRAB_RANGE := 3.0
const HOLD_DISTANCE := 1.8
const THROW_IMPULSE_PER_KG := 8.0
const MAX_THROW_IMPULSE := 60.0
## Vitesse maximale (radians/s) à laquelle un objet tenu pivote pour suivre le joueur.
const HELD_TURN_SPEED := 2.5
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
var held: RigidBody3D = null
## Vrai quand le joueur est baissé : plus petit, silencieux, et les gardes le repèrent moins vite.
var crouching := false
var _capsule: CapsuleShape3D
var _collider: CollisionShape3D
var _step_timer := 0.0
## Angle de l'objet tenu par rapport au joueur (un multiple d'un quart de tour).
var _held_yaw_offset := 0.0


func _ready() -> void:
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
	add_child(camera)

	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -GRAB_RANGE)
	ray.add_exception(self)
	camera.add_child(ray)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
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
	elif event.is_action_pressed("grab"):
		_try_grab()
	elif event.is_action_released("grab"):
		release()
	elif event.is_action_pressed("throw"):
		_throw()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var speed := WALK_SPEED
	var step_loudness := 0.25 # Pour les gardes (0 = ils n'entendent rien).
	var step_interval := 0.45 # Secondes entre deux pas.
	var step_volume := -8.0 # Volume du bruit de pas pour le joueur (dB).
	_update_crouch(delta)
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
	if held:
		# Plus l'objet est lourd, plus on avance lentement.
		speed = minf(speed, clampf(Tuning.STRENGTH * 4.0 / held.mass, 0.8, WALK_SPEED))

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (transform.basis * Vector3(input.x, 0.0, input.y)).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	move_and_slide()

	_footsteps(delta, input.length() > 0.1, step_loudness, step_interval, step_volume)
	_update_held()


## Le point du joueur que les gardes essaient de voir (plus bas quand il est baissé).
func aim_point() -> Vector3:
	return global_position + Vector3(0.0, CROUCH_TARGET if crouching else STAND_TARGET, 0.0)


func _update_crouch(delta: float) -> void:
	if Input.is_action_pressed("crouch"):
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


func release() -> void:
	if held == null:
		return
	if is_instance_valid(held):
		remove_collision_exception_with(held)
	held = null


func _try_grab() -> void:
	ray.force_raycast_update()
	var target := ray.get_collider()
	if target is RigidBody3D:
		held = target as RigidBody3D
		held.sleeping = false
		# L'objet tournera avec le joueur, calé sur le quart de tour le plus proche :
		# face à une porte, un meuble se présente droit et passe sans se coincer.
		var offset := _yaw_of(held) - global_rotation.y
		_held_yaw_offset = snappedf(offset, PI / 2.0)
		Sfx.play_3d("impact/impactSoft_medium", held.global_position, -12.0)
		# Évite que le joueur pousse lui-même l'objet qu'il porte.
		add_collision_exception_with(held)


func _throw() -> void:
	if held == null or held.mass > Tuning.LIFT_LIMIT:
		return
	var body := held
	release()
	var impulse := minf(body.mass * THROW_IMPULSE_PER_KG, MAX_THROW_IMPULSE)
	body.apply_central_impulse(-camera.global_transform.basis.z * impulse)
	Sfx.play_3d("impact/impactSoft_heavy", body.global_position, -10.0, 0.2)


func _update_held() -> void:
	if held == null:
		return
	if not is_instance_valid(held):
		held = null
		return
	var target := camera.global_position - camera.global_transform.basis.z * HOLD_DISTANCE
	var to_target := target - held.global_position
	if to_target.length() > GRAB_RANGE + 1.5:
		release() # L'objet est resté coincé : on le lâche.
		return
	var max_speed := clampf(Tuning.STRENGTH * 4.0 / held.mass, 0.8, 10.0)
	var desired := to_target * 12.0
	if desired.length() > max_speed:
		desired = desired.normalized() * max_speed
	if held.mass > Tuning.LIFT_LIMIT:
		# Trop lourd pour être soulevé seul : on le traîne au sol.
		desired.y = held.linear_velocity.y
	held.linear_velocity = desired
	# Il pivote pour garder le même angle par rapport au joueur, et ne bascule pas.
	var yaw_error := wrapf(global_rotation.y + _held_yaw_offset - _yaw_of(held), -PI, PI)
	var turn := clampf(yaw_error * 8.0, -HELD_TURN_SPEED, HELD_TURN_SPEED)
	held.angular_velocity = Vector3(held.angular_velocity.x * 0.8, turn, held.angular_velocity.z * 0.8)


func _footsteps(delta: float, moving: bool, loudness: float, interval: float, volume_db: float) -> void:
	if not moving or not is_on_floor():
		_step_timer = 0.0
		return
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = interval
		var surface := Sfx.surface_at(get_world_3d(), global_position, [get_rid()])
		Sfx.play_3d("impact/footstep_" + surface, global_position, volume_db)
		if loudness > 0.0:
			NoiseBus.emit_noise(global_position, loudness)


## Direction horizontale d'un objet (angle autour de l'axe vertical), même s'il est penché.
func _yaw_of(body: Node3D) -> float:
	var forward := body.global_transform.basis.z
	return atan2(forward.x, forward.z)
