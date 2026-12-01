extends SceneTree
# Test des nouveautés : menus, valeur affichée, pertes, baie vitrée, porte de derrière, résumé de fin.

var main: Node
var frame := 0
var p: Node3D

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _item(n: String) -> RigidBody3D:
	for c in main.level.get_children():
		if c.has_method("describe") and c.item_name == n:
			return c
	return null

func _esc() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	main._unhandled_input(ev) if not paused else main.menu._unhandled_input(ev)

func _process(_delta: float) -> bool:
	frame += 1
	if frame == 3:
		p = main.player
		print("[titre] pause=", paused, " menu visible=", main.menu.visible, " sous-titre=", main.menu._subtitle.text)
		main.menu._on_play()
		print("[Jouer] pause=", paused, " menu visible=", main.menu.visible)
		for g in main.guards:
			g.set_physics_process(false)
	if frame == 6:
		_esc()
	if frame == 9:
		print("[Echap] pause=", paused, " menu=", main.menu._subtitle.text, " reprendre visible=", main.menu._resume_button.visible)
		_esc()
	if frame == 12:
		print("[Echap encore] pause=", paused, " menu visible=", main.menu.visible)
		# Valeur au-dessus de la console visée.
		var console := _item("Console de jeu")
		p.global_position = Vector3(console.global_position.x, 0.1, console.global_position.z + 1.6)
		p.rotation.y = 0.0
		p.camera.rotation.x = -0.59
	if frame == 90:
		var console := _item("Console de jeu")
		print("[visee] objet=", p.get_aimed().item_name if p.get_aimed() else "rien", " etiquette=", console._value_label.visible, " '", console._value_label.text, "'")
		# Le vase est jeté par terre : il perd de la valeur, montant rouge affiché.
		var vase := _item("Vase Ming")
		vase.global_position = Vector3(2.0, 1.5, -0.5)
		vase.sleeping = false
		vase._hit_cooldown = 0.0
		vase.linear_velocity = Vector3(0, -6.0, 0)
	if frame == 150:
		var popups: Array = main.level.get_children().filter(func(c): return c is Label3D)
		print("[vase] ", _item("Vase Ming").describe().replace("\n", " "), " | etiquettes rouges : ", popups.map(func(l): return l.text))
		# Porte de derrière : chemin de la salle à manger vers le jardin est.
		var map: RID = main.get_world_3d().navigation_map
		var path := NavigationServer3D.map_get_path(map, Vector3(5, 0.1, -3), Vector3(11, 0.1, -3), true)
		var length := 0.0
		for i in range(1, path.size()):
			length += path[i - 1].distance_to(path[i])
		print("[porte de derriere] chemin ", snappedf(length, 0.1), " m (direct = 6 m)")
		# Baie vitrée : bloquée avant, on lance la console dedans.
		var glass: Node = null
		for c in main.level.get_children():
			if c.has_method("take_hit") and c is StaticBody3D:
				glass = c
		var xf := Transform3D(Basis(), Vector3(-7.4, 0.1, 2.2))
		print("[vitre intacte] le joueur passe ? ", not p.test_move(xf, Vector3(-1.5, 0, 0)))
		main.guards[0].set_physics_process(true)
		main.guards[0].global_position = Vector3(-3.0, 0.1, 0.5)
		var console := _item("Console de jeu")
		console.global_position = Vector3(-6.5, 1.1, 3.0)
		console.sleeping = false
		console._hit_cooldown = 0.0
		console.linear_velocity = Vector3(-8.0, 0, 0)
	if frame == 180:
		var still: Array = main.level.get_children().filter(func(c): return c is StaticBody3D and c.has_method("take_hit"))
		var xf := Transform3D(Basis(), Vector3(-7.4, 0.1, 2.2))
		print("   console a ", _item("Console de jeu").global_position.snapped(Vector3.ONE * 0.1))
		print("[vitre apres le lancer] cassee=", still.is_empty(), " le joueur passe ? ", not p.test_move(xf, Vector3(-1.5, 0, 0)), " garde=", main.guards[0].state)
		main.guards[0].set_physics_process(false)
		# Fin de partie réussie avec la télé dans la zone.
		var tv := _item("Télévision")
		tv.global_position = Vector3(0, 0.6, 12.25)
		tv.sleeping = false
		p.global_position = Vector3(1.0, 0.1, 12.0)
	if frame == 400:
		print("   console (5 s plus tard) a ", _item("Console de jeu").global_position.snapped(Vector3.ONE * 0.1), " dort=", _item("Console de jeu").sleeping)
	if frame == 410:
		main._finish(true)
		print("[fin] ", main.hud.end_label.text.replace("\n", " / "))
		print("[details] ", main.hud.details_label.text.replace("\n", " / "))
		quit()
	return false
