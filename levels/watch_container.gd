extends RigidBody3D
## Le conteneur de montres, le butin vedette du port. Il est tout en haut d'une pile :
## il faut le descendre avec la grue, puis couper son cadenas (E maintenue, bien plus vite
## avec la pince coupante) pour ouvrir ses portes. Dedans : des montres de luxe.
##
## Tant qu'il est fermé, son contenu voyage avec lui. Seul l'hôte le simule.

const Tuning := preload("res://core/tuning.gd")
const Surfaces := preload("res://levels/surfaces.gd")

const SIZE := Vector3(2.44, 2.59, 6.06)
const COLOR := Color(0.92, 0.42, 0.08)

var opened := false
var progress := 0.0
## Le contenu : des paires [objet de butin, position dans le conteneur].
var contents: Array = []

var _doors: Array[Node3D] = []
var _door_shape: CollisionShape3D
var _padlock: Node3D
var _noise_timer := 0.0
var _net_transform := Transform3D.IDENTITY
var _has_net := false


func _ready() -> void:
	add_to_group(&"forcable")
	add_to_group(&"conteneur")
	mass = 3000.0
	collision_layer = 1
	collision_mask = 1 | 2
	if not Net.is_host():
		freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		freeze = true
	var h := SIZE / 2.0
	var t := 0.1
	# Plancher, toit, côtés, fond (à l'avant, -Z), et les portes à l'arrière (+Z).
	_wall(Vector3(SIZE.x, t, SIZE.z), Vector3(0.0, -h.y + t / 2.0, 0.0))
	_wall(Vector3(SIZE.x, t, SIZE.z), Vector3(0.0, h.y - t / 2.0, 0.0))
	for side in [-1.0, 1.0]:
		_wall(Vector3(t, SIZE.y, SIZE.z), Vector3(side * (h.x - t / 2.0), 0.0, 0.0))
	_wall(Vector3(SIZE.x, SIZE.y, t), Vector3(0.0, 0.0, -h.z + t / 2.0))
	_door_shape = _shape(Vector3(SIZE.x, SIZE.y, t), Vector3(0.0, 0.0, h.z - t / 2.0))
	for side in [-1.0, 1.0]:
		# Chaque battant tourne autour de sa charnière, sur le bord du conteneur.
		var hinge := Node3D.new()
		hinge.position = Vector3(side * h.x, 0.0, h.z)
		add_child(hinge)
		_mesh(Vector3(h.x - 0.02, SIZE.y - 0.1, 0.06), Vector3(-side * h.x / 2.0, 0.0, 0.0), COLOR.darkened(0.2), hinge)
		for x in [0.3, 0.75]:
			_mesh(Vector3(0.05, SIZE.y - 0.3, 0.05), Vector3(-side * h.x * x, 0.0, 0.05), Color(0.7, 0.72, 0.75), hinge)
		_doors.append(hinge)
	_padlock = Node3D.new()
	_padlock.position = Vector3(0.0, -h.y + 1.2, h.z + 0.08)
	add_child(_padlock)
	_mesh(Vector3(0.14, 0.16, 0.06), Vector3.ZERO, Color(0.95, 0.75, 0.15), _padlock)
	var label := Label3D.new()
	label.text = "MONTRES DE LUXE"
	label.font_size = 64
	label.outline_size = 10
	label.modulate = Color(1.0, 0.9, 0.6)
	label.position = Vector3(h.x + 0.02, 0.6, 0.0)
	label.rotation_degrees.y = 90.0
	add_child(label)


func _wall(size: Vector3, pos: Vector3) -> void:
	_shape(size, pos)
	_mesh(size, pos, COLOR, self)


func _shape(size: Vector3, pos: Vector3) -> CollisionShape3D:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = pos
	add_child(col)
	return col


func _mesh(size: Vector3, pos: Vector3, color: Color, parent: Node) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	Surfaces.apply(mat, "metal", 0.6)
	box.material = mat
	mesh.mesh = box
	mesh.position = pos
	parent.add_child(mesh)


## Pour la grue : la moitié de la hauteur du conteneur.
func half_height() -> float:
	return SIZE.y / 2.0


## Range un objet de butin dans le conteneur (il voyage avec lui tant que c'est fermé).
func add_content(item: RigidBody3D, offset: Vector3) -> void:
	contents.append([item, offset])
	if Net.is_host():
		item.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		item.freeze = true
	# Tant que c'est fermé, le contenu ne gêne pas le conteneur (sinon la grue ne le soulève plus).
	add_collision_exception_with(item)
	item.global_transform = global_transform * Transform3D(Basis(), offset)


func is_on_ground() -> bool:
	return global_position.y < SIZE.y / 2.0 + 0.6


func _padlock_point() -> Vector3:
	return _padlock.global_position


## Hôte : à chaque image de physique.
func host_tick(delta: float, players: Array) -> void:
	if opened:
		return
	for entry in contents:
		var item: RigidBody3D = entry[0]
		if is_instance_valid(item):
			item.global_transform = global_transform * Transform3D(Basis(), entry[1])
	if not is_on_ground():
		return
	var rate := 0.0
	for p in players:
		if p.get("interacting") and _flat(p.global_position, _padlock_point()) <= 1.6:
			rate = maxf(rate, Tuning.CUTTERS_SPEED if Net.has_equipment(p.get("peer_id"), "pince") else 1.0)
	if rate <= 0.0:
		return
	progress = minf(1.0, progress + delta * rate / Tuning.PADLOCK_TIME)
	# Sans pince, on s'acharne sur le cadenas : ça s'entend.
	_noise_timer -= delta
	if rate < Tuning.CUTTERS_SPEED and _noise_timer <= 0.0:
		_noise_timer = 1.0
		NoiseBus.emit_noise(_padlock_point(), 0.5)
		Sfx.play_3d_all("impact/impactMetal_light", _padlock_point(), -2.0)
	if progress >= 1.0:
		if Net.is_online():
			_open.rpc()
		else:
			_open()


@rpc("authority", "call_local", "reliable")
func _open() -> void:
	if opened:
		return
	opened = true
	progress = 1.0
	_padlock.visible = false
	_door_shape.disabled = true
	for i in _doors.size():
		var side := -1.0 if i == 0 else 1.0
		_doors[i].create_tween().tween_property(_doors[i], "rotation:y", side * deg_to_rad(110.0), 0.8)
	Sfx.play_3d("impact/impactMetal_heavy", global_position, 0.0)
	for entry in contents:
		var item: RigidBody3D = entry[0]
		if is_instance_valid(item):
			remove_collision_exception_with(item)
			if Net.is_host():
				item.freeze = false
	var hud: Node = get_tree().current_scene.get("hud") if get_tree().current_scene else null
	if hud:
		hud.call("flash", "Le conteneur est ouvert : les montres sont à vous !", Color(1.0, 0.85, 0.3))


func hint_for(p: Node3D) -> String:
	if opened:
		return ""
	if _flat(p.global_position, _padlock_point()) <= 1.6 and absf(p.global_position.y - _padlock_point().y) < 2.0:
		if progress > 0.0:
			return "Tu coupes le cadenas : %d %%" % int(progress * 100.0)
		return "Maintiens E pour couper le cadenas du conteneur de montres"
	if not is_on_ground() and _flat(p.global_position, global_position) < 7.0:
		return "Le conteneur de montres est tout en haut de la pile : descends-le avec la grue !"
	return ""


func _physics_process(delta: float) -> void:
	if not Net.is_host() and _has_net:
		var t := minf(1.0, delta * 12.0)
		var rotation_now := global_transform.basis.get_rotation_quaternion()
		global_transform = Transform3D(Basis(rotation_now.slerp(_net_transform.basis.get_rotation_quaternion(), t)),
			global_position.lerp(_net_transform.origin, t))


func net_state() -> Array:
	return [global_position, global_transform.basis.get_rotation_quaternion(), progress, opened]


func net_apply(state: Variant) -> void:
	if not state is Array or (state as Array).size() < 4:
		return
	_net_transform = Transform3D(Basis(state[1] as Quaternion), state[0])
	progress = state[2]
	if state[3] and not opened:
		_open()
	if not _has_net:
		global_transform = _net_transform
	_has_net = true


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
