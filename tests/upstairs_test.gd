extends SceneTree
# Test de l'étage : chemins des gardes, montée de l'escalier, garde de l'étage, butin d'en haut.

var main: Node
var frame := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _st(g) -> String:
	return ["PATROUILLE", "ENQUETE", "POURSUITE", "ASSOMME", "COURT_A_L_ALARME"][g.state]

func _find(n: String) -> Node3D:
	for c in main.level.loot_items():
		if c.item_name == n:
			return c
	return null

func _hold(g, pos: Vector3, yaw: float) -> void:
	var r: Array[Vector3] = [pos]
	g.route = r
	g._route_index = 0
	g.global_position = pos
	g.rotation.y = yaw
	g._start_patrol()

func _physics_process(_delta: float) -> bool:
	frame += 1
	var p = main.player
	var g2 = main.guards[2]
	if frame == 5:
		print("gardes : ", main.guards.size(), " ; garde de l'étage a ", g2.global_position.snapped(Vector3.ONE * 0.1))
		for g in [main.guards[0], main.guards[1]]:
			_hold(g, Vector3(25, 0.1, -15), 0.0)
		# Le joueur est en bas de l'escalier, tourné vers l'ouest (vers le haut des marches).
		p.global_position = Vector3(2.4, 0.1, 0.0)
		p.rotation.y = deg_to_rad(90.0)
		p.camera.rotation.x = 0.0
	if frame == 10:
		var map: RID = main.get_world_3d().navigation_map
		var path := NavigationServer3D.map_get_path(map, Vector3(0, 0.1, 3), Vector3(4, 3.3, -3), true)
		var end: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
		print("chemin salon -> chambre : ", path.size(), " points, fin ", end.snapped(Vector3.ONE * 0.1))
		Input.action_press("move_forward")
	if frame == 160:
		Input.action_release("move_forward")
		print("joueur apres 2,5 s de marche : ", p.global_position.snapped(Vector3.ONE * 0.1), " (en haut si y ~ 3.2)")
		p.set_physics_process(false)
		p.global_position = Vector3(0, 40, 30) # hors d'atteinte en attendant la suite
	if frame == 300:
		print("garde de l'étage apres 5 s : ", g2.global_position.snapped(Vector3.ONE * 0.1), " etat ", _st(g2))
		# Le garde de l'étage repère le joueur.
		p.set_physics_process(false)
		_hold(g2, Vector3(-4.0, 3.3, 3.0), deg_to_rad(-90.0)) # regarde vers l'est
		p.global_position = Vector3(-0.5, 3.3, 3.0)
	if frame == 400:
		print("garde de l'étage : ", _st(g2), " a ", g2.global_position.snapped(Vector3.ONE * 0.1))
		p.global_position = Vector3(0, 40, 30) # le joueur disparaît (hors d atteinte)
	if frame > 400 and frame % 120 == 0 and frame < 1400 and not main.level.alarm.ringing:
		print("  [", frame, "] garde ", _st(g2), " a ", g2.global_position.snapped(Vector3.ONE * 0.1))
	if frame == 1400:
		print("alarme : sonne=", main.level.alarm.ringing, " raison=", main.level.alarm.reason, " ; garde ", _st(g2), " a ", g2.global_position.snapped(Vector3.ONE * 0.1))
		_hold(g2, Vector3(25, 0.1, -12), 0.0)
		# Le butin de l'étage va dans le sac.
		for n in ["Collier de diamants", "Lingot d'or"]:
			var item := _find(n)
			main._host_grab(p, item) if false else null
		p.global_position = Vector3(1.6, 3.3, -3.0)
	if frame == 1405:
		var item := _find("Collier de diamants")
		var to: Vector3 = item.global_position - p.camera.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	if frame == 1407:
		p.ray.force_raycast_update()
		p._try_grab()
		print("attrape=", p.caught, " fini=", main.finished, " ; collier -> sac : ", p.bag.size(), " ; HUD '", main.hud.secured_label.text.replace("\n", " / "), "'")
		for n in ["Statue en bronze", "Guitare de collection", "Lingot d'or"]:
			var it := _find(n)
			print("  ", n, " a ", it.global_position.snapped(Vector3.ONE * 0.01), " valeur ", it.current_value())
		quit()
	return false
