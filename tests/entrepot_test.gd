extends SceneTree
# Test de l'entrepôt du port : la carte, le chariot élévateur (monter, conduire, lever une
# palette de 300 kg), la grue (descendre le conteneur de montres) et le cadenas du conteneur.

var main: Node
var t := 0
var level: Node
var p: Node3D
var start := Vector3.ZERO

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = "entrepot"
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _press(action: String, on: bool) -> void:
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)

func _physics_process(_delta: float) -> bool:
	t += 1
	level = main.level
	p = main.player
	var lift: Node3D = level.forklift
	var crane: Node3D = level.crane
	var box: RigidBody3D = level.watch_container
	if t == 5:
		for g in main.guards:
			g.set_physics_process(false)
			g.global_position = Vector3(40.0, 0.1, 40.0 + main.guards.find(g) * 3.0)
		if main.dog:
			main.dog.set_physics_process(false)
			main.dog.global_position = Vector3(-40.0, 0.1, 40.0)
		var map: RID = main.get_world_3d().navigation_map
		var path := NavigationServer3D.map_get_path(map, level.player_spawn, Vector3(-12.0, 0.1, 4.0), true)
		var end: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
		print("entrepot : %d objets, %d gardes, chien=%s ; chemin rue -> entrepot : fin %s" % [level.loot_items().size(),
			main.guards.size(), main.dog != null, end.snapped(Vector3.ONE * 0.1)])
		print("conteneur en haut de la pile : y=%.2f au sol=%s" % [box.global_position.y, box.is_on_ground()])
		# On monte dans le chariot élévateur.
		p.global_position = lift.seat_position() + Vector3(1.0, 0.0, 0.0)
	if t == 8:
		_press("interact", true)
	if t == 10:
		_press("interact", false)
	if t == 12:
		print("au volant du chariot : %s" % (p.vehicle == lift))
		start = lift.global_position
		_press("move_forward", true)
	if t == 72:
		_press("move_forward", false)
		print("chariot : %.1f m en 1 s" % lift.global_position.distance_to(start))
		# Une palette de 300 kg juste devant les fourches.
		var pallet: RigidBody3D = level.loot_items()[0]
		pallet.global_position = lift._fork_point() + Vector3(0.0, 0.7, 0.0)
		pallet.linear_velocity = Vector3.ZERO
	if t == 90:
		_press("jump", true)
	if t == 92:
		_press("jump", false)
		print("charge sur les fourches : %s" % (lift.load_item.get("item_name") if lift.load_item else "rien"))
		_press("sprint", true)
	if t == 152:
		_press("sprint", false)
		var pallet: RigidBody3D = level.loot_items()[0]
		print("fourches a %.2f m ; palette a %.2f m du sol" % [lift.fork_height, pallet.global_position.y - 0.65])
		start = pallet.global_position
		_press("move_back", true)
	if t == 212:
		_press("move_back", false)
		var pallet: RigidBody3D = level.loot_items()[0]
		print("en reculant, la palette a suivi : %.1f m" % pallet.global_position.distance_to(start))
		_press("interact", true)
	if t == 214:
		_press("interact", false)
	if t == 218:
		print("descendu du chariot : %s" % (p.vehicle == null))
		# À la grue.
		p.global_position = crane.seat_position()
	if t == 222:
		_press("interact", true)
	if t == 224:
		_press("interact", false)
	if t == 228:
		print("aux commandes de la grue : %s" % (p.vehicle == crane))
		crane.hook = Vector3(box.global_position.x, 7.0, box.global_position.z)
	if t == 232:
		_press("jump", true)
	if t == 234:
		_press("jump", false)
		print("accroche : %s" % (crane.load_body == box))
	if t > 234 and t < 500:
		# On le monte tout en haut, puis on le promène au-dessus du parc, vers le sud.
		var goal := Vector3(box.global_position.x, 10.0, -1.0) if t < 280 else Vector3(6.5, 10.0, 6.0)
		crane.hook = crane.hook.move_toward(goal, 0.05)
	if t == 500:
		_press("crouch", true)
	if t == 700:
		_press("crouch", false)
		_press("jump", true)
	if t == 702:
		_press("jump", false)
	if t == 820:
		print("conteneur pose : y=%.2f au sol=%s, a (%.1f, %.1f)" % [box.global_position.y, box.is_on_ground(), box.global_position.x, box.global_position.z])
		_press("interact", true)
	if t == 822:
		_press("interact", false)
	if t == 826:
		# Le cadenas : à mains nues, 8 s.
		p.global_position = box._padlock_point() + box.global_transform.basis.z * 0.7
		p.global_position.y = 0.1
		_press("interact", true)
	if t == 1400:
		_press("interact", false)
		var free := 0
		for entry in box.contents:
			if not entry[0].freeze:
				free += 1
		print("cadenas coupe : ouvert=%s ; objets liberes : %d / %d" % [box.opened, free, box.contents.size()])
		quit()
	return false
