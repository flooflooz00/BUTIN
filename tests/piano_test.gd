extends SceneTree
# Test : traîner le piano du salon jusqu'à la camionnette, comme un vrai joueur
# (touches de déplacement, collisions), en suivant des points de passage.

var main: Node
var frame := 0
var piano: RigidBody3D
var p: Node
var wp := 0
var waypoints: Array[Vector3] = [
	Vector3(-2.5, 0, 3.6), Vector3(0.0, 0, 3.6), Vector3(0.0, 0, 8.5), Vector3(0.0, 0, 12.0)]
var last_pos := Vector3.ZERO
var stuck := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 5:
		p = main.player
		for g in main.guards:
			g.set_physics_process(false)
		for c in main.level.get_children():
			if c.has_method("describe") and c.item_name == "Piano à queue":
				piano = c
		print("piano a ", piano.global_position.snapped(Vector3.ONE * 0.01), " masse ", piano.mass)
		for c in piano.get_children():
			if c is CollisionShape3D:
				print("  forme ", c.shape, " ", c.shape.get("size"), " pos ", c.position)
		p.global_position = Vector3(-4.5, 0.1, 0.6)
		p.rotation.y = PI # regarde vers le sud (+z)
		p.camera.rotation.x = -0.45
	if frame == 10:
		p._try_grab()
		print("tenu : ", p.held.item_name if p.held else "rien")
		last_pos = piano.global_position
	if frame > 12 and frame < 2400 and wp < waypoints.size():
		if p.held == null:
			print("[", frame, "] LACHE ! piano ", piano.global_position.snapped(Vector3.ONE * 0.01), " joueur ", p.global_position.snapped(Vector3.ONE * 0.01))
			wp = 999
			return false
		var target := waypoints[wp]
		var flat := Vector3(piano.global_position.x, 0, piano.global_position.z)
		if flat.distance_to(target) < 0.5:
			print("[", frame, "] point ", wp, " atteint ", target)
			wp += 1
			if wp >= waypoints.size():
				Input.action_release("move_forward")
			return false
		# Le joueur se place derrière le piano et pousse vers le point visé.
		var dir := target - flat
		p.rotation.y = atan2(-dir.x, -dir.z)
		Input.action_press("move_forward")
		if frame % 60 == 0:
			var moved := piano.global_position.distance_to(last_pos)
			last_pos = piano.global_position
			print("[", frame, "] piano ", piano.global_position.snapped(Vector3.ONE * 0.01), " rot ", piano.rotation_degrees.snapped(Vector3.ONE), " joueur ", p.global_position.snapped(Vector3.ONE * 0.01), " bouge ", snappedf(moved, 0.01), " vitesse ", snappedf(piano.linear_velocity.length(), 0.01))
			if moved < 0.05:
				stuck += 1
				if stuck >= 4:
					print("BLOQUE vers le point ", wp, " ", target)
					_contacts()
					wp = 999
	if frame == 2400 or wp == 999 or (wp >= waypoints.size() and frame % 30 == 0):
		Input.action_release("move_forward")
		print("FIN piano ", piano.global_position.snapped(Vector3.ONE * 0.01), " dans la zone : ", main.level.extraction_zone.secured_items().has(piano), " valeur ", piano.current_value())
		quit()
	return false

func _contacts() -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	for c in piano.get_children():
		if c is CollisionShape3D:
			q.shape = c.shape
			q.transform = c.global_transform.scaled_local(Vector3.ONE * 1.05)
	q.collision_mask = 3
	q.exclude = [piano.get_rid()]
	for hit in piano.get_world_3d().direct_space_state.intersect_shape(q, 16):
		var col: Object = hit["collider"]
		print("  touche : ", col.name, " ", (col as Node3D).global_position.snapped(Vector3.ONE * 0.01), " ", col.get_meta("surface", ""))
