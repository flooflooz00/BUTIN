extends SceneTree
# Test du musée : carte, caméra, laser, console de sécurité, statue de 300 kg.

var main: Node
var frame := 0
var part := 1
var t := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = "musee"
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _park_guards() -> void:
	for i in main.guards.size():
		main.guards[i].set_physics_process(false)
		main.guards[i].global_position = Vector3(30.0 + i * 3.0, 0.1, -30.0)

func _physics_process(_delta: float) -> bool:
	frame += 1
	if current_scene != main:
		main = current_scene
		part += 1
		t = 0
		print("--- partie %d" % part)
	t += 1
	var level = main.level
	var p = main.player
	var a = level.alarm
	if part == 1:
		if t == 5:
			var cams: Array = level.get_children().filter(func(n): return n.is_in_group(&"securite") and n.has_method("setup") and n.get("sweep") != null)
			print("musee : %d objets, %d gardes, chien=%s, %d cameras, %d lasers" % [level.loot_items().size(), main.guards.size(),
				main.dog != null, cams.size(), level.get_children().filter(func(n): return n.get("blink_period") != null).size()])
			var map: RID = main.get_world_3d().navigation_map
			var path := NavigationServer3D.map_get_path(map, level.player_spawn, Vector3(0.0, 0.1, -6.5), true)
			var end: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
			print("chemin dehors -> galerie centrale : %d points, fin %s" % [path.size(), end.snapped(Vector3.ONE * 0.1)])
			_park_guards()
			p.set_physics_process(false)
			# Debout au milieu de la galerie centrale, face à sa caméra.
			p.global_position = Vector3(0.0, 0.1, -6.0)
		if t == 400:
			print("6 s dans la galerie centrale : alarme=%s raison=%s" % [a.ringing, a.reason])
			root.get_node("Profil").add_money(3000) # De quoi repayer l'entrée.
			root.get_node("Net").start_heist() # Deuxième partie.
	elif part == 2:
		if t == 5:
			_park_guards()
			p.set_physics_process(false)
			# Un laser à mi-hauteur (G1-G2) : on le traverse debout.
			p.global_position = Vector3(-4.6, 0.1, -4.0)
		if t >= 10 and t < 40:
			p.global_position += Vector3(0.05, 0.0, 0.0)
		if t == 60:
			print("traverse du laser debout : alarme=%s raison=%s" % [a.ringing, a.reason])
			root.get_node("Profil").add_money(3000)
			root.get_node("Net").start_heist() # Troisième partie.
	elif part == 3:
		if t == 5:
			_park_guards()
			# On coupe la sécurité à la console (3 s).
			p.global_position = level.get_node("Console").global_position + Vector3(0.0, 0.05, -1.0)
			Input.action_press("interact")
		if t == 100:
			print("indice : '%s'" % main.hud.hint_label.text)
		if t == 200:
			Input.action_release("interact")
			var cams_on := 0
			for n in main.get_tree().get_nodes_in_group(&"securite"):
				if n.active:
					cams_on += 1
			print("console : coupee=%s ; securite encore active : %d" % [level.get_node("Console").done, cams_on])
			p.set_physics_process(false)
			p.global_position = Vector3(-4.6, 0.1, -4.0)
		if t >= 205 and t < 235:
			p.global_position += Vector3(0.05, 0.0, 0.0)
		if t == 240:
			print("traverse du laser coupe : alarme=%s (attendu false)" % a.ringing)
			# La statue de 300 kg : on la traîne, seul.
			var statue = level.loot_items()[0]
			p.set_physics_process(true)
			p.global_position = statue.global_position + Vector3(0.0, -1.75, 1.7)
			p.rotation.y = 0.0
			p.camera.rotation.x = 0.0
			statue.set_meta("depart", statue.global_position)
			print("objet vise : %s" % statue.item_name)
		if t == 245:
			p.ray.force_raycast_update()
			p._try_grab()
			print("je tiens : %s" % (p.held.get("item_name") if p.held else "rien"))
			Input.action_press("move_back")
		if t == 365:
			Input.action_release("move_back")
			var statue = level.loot_items()[0]
			print("statue trainee seul en 2 s : %.1f m (lente : elle pese 300 kg)" % statue.global_position.distance_to(statue.get_meta("depart")))
			quit()
	return false
