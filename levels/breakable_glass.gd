extends StaticBody3D
## Vitre qu'on peut casser en lançant un objet assez lourd dedans.
## Une fois cassée, elle laisse un passage… mais le bruit attire les gardes.
##
## Elle est sur la couche de collision 2 : le joueur et le butin s'y cognent,
## mais les gardes voient à travers (leur regard ne teste que la couche 1).

const Tuning := preload("res://core/tuning.gd")

var _size := Vector3.ONE
var _broken := false
var _material: StandardMaterial3D


func setup(size: Vector3) -> void:
	_size = size
	collision_layer = 2
	collision_mask = 0

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	add_child(col)

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	_material = mat
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.55, 0.75, 1.0, 0.35)
	mat.roughness = 0.05
	mat.metallic = 0.3
	box.material = mat
	mesh.mesh = box
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)

	# Montant central : il casse avec la vitre.
	var post := MeshInstance3D.new()
	var post_box := BoxMesh.new()
	post_box.size = Vector3(size.x + 0.04, size.y, 0.08)
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.95, 0.95, 0.92)
	post_box.material = white
	post.mesh = post_box
	add_child(post)


## Appelé par un objet de butin qui heurte la vitre.
## C'est l'hôte qui décide : la vitre casse alors chez tous les joueurs.
func take_hit(momentum: float) -> void:
	if _broken or momentum < Tuning.GLASS_BREAK_MOMENTUM:
		return
	NoiseBus.emit_noise(global_position, 1.0) # Tous les gardes à 14 m l'entendent.
	# La vitre est reliée à l'alarme (si personne ne l'a coupée).
	var alarm := get_tree().get_first_node_in_group(&"alarme")
	if alarm:
		alarm.call("trigger", "vitre")
	if Net.is_online():
		_shatter.rpc()
	else:
		_shatter()


@rpc("authority", "call_local", "reliable")
func _shatter() -> void:
	if _broken:
		return
	_broken = true
	Sfx.play_3d("impact/impactGlass_heavy", global_position, 6.0)
	Sfx.play_3d("impact/impactGlass_medium", global_position, 4.0, 0.2)
	_spawn_shards()
	if Net.is_host():
		_wake_neighbours()
	queue_free()


## Réveille les objets posés contre la vitre : sans elle, ils doivent tomber
## (le moteur physique « endort » les objets immobiles pour gagner du temps).
func _wake_neighbours() -> void:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = _size + Vector3.ONE * 0.6
	query.shape = shape
	query.transform = global_transform
	query.collision_mask = 1
	for hit in get_world_3d().direct_space_state.intersect_shape(query, 32):
		var body: Object = hit["collider"]
		if body is RigidBody3D:
			(body as RigidBody3D).sleeping = false


## Quelques éclats de verre qui tombent au sol, puis disparaissent.
func _spawn_shards() -> void:
	for i in 10:
		var shard := RigidBody3D.new()
		shard.mass = 0.2
		shard.collision_layer = 0 # Les éclats ne gênent personne.
		shard.collision_mask = 1
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		var s := Vector3(randf_range(0.1, 0.3), randf_range(0.1, 0.3), 0.02)
		shape.size = s
		col.shape = shape
		shard.add_child(col)
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = s
		box.material = _material
		mesh.mesh = box
		shard.add_child(mesh)
		get_parent().add_child(shard)
		shard.global_position = global_position + Vector3(
			randf_range(-_size.x, _size.x) / 2.0, randf_range(-_size.y, _size.y) / 2.0, randf_range(-_size.z, _size.z) / 2.0)
		shard.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		shard.linear_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(0.0, 1.5), randf_range(-1.5, 1.5))
		get_tree().create_timer(6.0).timeout.connect(shard.queue_free)
