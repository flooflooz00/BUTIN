extends SceneTree
# Test du yacht : la carte se construit, le bateau tangue, le butin glisse sur le pont,
# les gardes trouvent leur chemin jusqu'au pont supérieur, et on monte à bord par la passerelle.

var main: Node
var t := 0
var start := {}

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = "yacht"
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _physics_process(_delta: float) -> bool:
	t += 1
	var level = main.level
	var p = main.player
	if t == 5:
		for g in main.guards:
			g.set_physics_process(false)
			g.global_position = Vector3(40.0, 0.1, 40.0 + main.guards.find(g) * 3.0)
		var map: RID = main.get_world_3d().navigation_map
		for goal in [Vector3(0.0, 0.3, 0.0), Vector3(1.0, 2.85, 2.0)]:
			var path := NavigationServer3D.map_get_path(map, Vector3(-14.0, 0.1, 8.0), goal, true)
			var end: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
			print("chemin quai -> %s : fin %s" % [goal, end.snapped(Vector3.ONE * 0.1)])
		print("yacht : %d objets, %d gardes, chien=%s" % [level.loot_items().size(), main.guards.size(), main.dog != null])
		for item in level.loot_items():
			start[item] = item.global_position
		# On marche vers la passerelle, puis à bord.
		p.global_position = Vector3(-7.0, 0.1, 7.0)
		p.rotation.y = 0.0
		Input.action_press("move_forward")
	if t == 125:
		Input.action_release("move_forward")
		print("a bord par la passerelle : joueur a z=%.1f y=%.2f (pont a z<4)" % [p.global_position.z, p.global_position.y])
	if t == 600:
		var rolls: Array = []
		var moved := 0
		var damaged := 0
		for item in level.loot_items():
			if item.global_position.distance_to(start[item]) > 0.15:
				moved += 1
			if item.value < item.base_value:
				damaged += 1
		print("apres 10 s : roulis %.1f deg ; objets qui ont glisse : %d / %d ; abimes : %d" % [rad_to_deg(level.yacht.rotation.x), moved,
			level.loot_items().size(), damaged])
		quit()
	return false
