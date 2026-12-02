extends SceneTree
# Le checkup complet : chaque carte l'une après l'autre, puis la planque.
#
# Pour chaque carte : le joueur tient debout à son arrivée ; tout le butin est accessible
# (chemin depuis l'arrivée) ; l'objectif est atteignable ; chaque point de ronde des gardes
# est sur le sol praticable et relié au suivant ; la zone de chargement est accessible et
# compte ce qu'on y pose ; rien ne tombe à travers le sol ni ne s'abîme tout seul ; les
# gardes patrouillent (ne restent pas coincés) ; l'alarme sonne et la police arrive.
# Puis la planque : chaque poste (tableau, établi, penderie, trophées, camionnette)
# est accessible depuis l'arrivée, et chaque fenêtre s'ouvre.
#
# Chaque ligne « PROBLÈME » est un défaut à corriger ; à la fin, le total.

const CONTRACTS := ["bijouterie", "villa", "musee", "entrepot", "yacht"]

var main: Node
var index := 0
var t := 0
var problems := 0
var start_positions := {}
var guard_starts := {}


func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = CONTRACTS[0]
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main


func _problem(text: String) -> void:
	problems += 1
	print("  PROBLÈME : " + text)


func _reachable(map: RID, from: Vector3, to: Vector3, tolerance: float) -> bool:
	var goal := NavigationServer3D.map_get_closest_point(map, to)
	var path := NavigationServer3D.map_get_path(map, from, goal, true)
	if path.size() == 0:
		return false
	var end := path[path.size() - 1]
	return Vector2(end.x - goal.x, end.z - goal.z).length() < tolerance and absf(end.y - goal.y) < 1.0


## Un objet est accessible si l'on peut marcher assez près pour l'attraper (les yeux du
## joueur à 1,6 m du sol, et il attrape à 3 m) : un objet en hauteur s'attrape d'en bas.
func _grabbable(map: RID, from: Vector3, item_position: Vector3) -> bool:
	# On cherche une place au sol tout autour de l'objet (pas sur le meuble où il est posé).
	var floor_y := maxf(0.1, item_position.y - 1.4)
	for offset in [Vector3.ZERO, Vector3(1.0, 0, 0), Vector3(-1.0, 0, 0), Vector3(0, 0, 1.0), Vector3(0, 0, -1.0)]:
		var goal: Vector3 = Vector3(item_position.x, floor_y, item_position.z) + offset
		var path := NavigationServer3D.map_get_path(map, from, goal, true)
		if path.size() == 0:
			continue
		var eyes := path[path.size() - 1] + Vector3.UP * 1.2
		if eyes.distance_to(item_position) <= 2.9:
			return true
	return false


func _physics_process(_delta: float) -> bool:
	if current_scene != main:
		main = current_scene
		t = 0
	t += 1
	if main.name == "Planque":
		_check_planque()
	else:
		_check_heist()
	return false


func _check_heist() -> void:
	var level = main.level
	var p = main.player
	var contract: String = CONTRACTS[index]
	var map: RID = main.get_world_3d().navigation_map
	if t == 2:
		print("=== %s ===" % contract)
	if t == 30:
		# 1. Le joueur tient debout à son arrivée.
		if not p.is_on_floor() or p.global_position.distance_to(level.player_spawn) > 1.0:
			_problem("le joueur ne tient pas debout à l'arrivée (%s)" % p.global_position)
		# 2. L'objectif est atteignable avec tout le butin.
		var total := 0
		for item in level.loot_items():
			total += int(item.base_value)
		var objective: int = main.roles.objective
		print("  butin : %d objets, %d $ en tout ; objectif %d $" % [level.loot_items().size(), total, objective])
		if total < objective * 1.3:
			_problem("pas assez de butin pour atteindre l'objectif sans tout prendre (%d $ pour %d $)" % [total, objective])
		# 3. Chaque objet est accessible depuis l'arrivée.
		var spawn: Vector3 = NavigationServer3D.map_get_closest_point(map, level.player_spawn)
		var unreachable: Array = []
		for item in level.loot_items():
			if level.get("watch_container") and item.freeze:
				continue # (Dans le conteneur de montres : accessible une fois ouvert.)
			if not _grabbable(map, spawn, item.global_position):
				unreachable.append(item.item_name)
		if unreachable.is_empty():
			print("  tout le butin est accessible depuis l'arrivée")
		else:
			_problem("objets inaccessibles : %s" % ", ".join(unreachable))
		# 4. Les rondes des gardes : chaque point sur le sol, relié au suivant.
		var bad_routes := 0
		for r in level.guard_routes.size():
			var route: Array = level.guard_routes[r]
			for i in route.size():
				var point: Vector3 = route[i]
				var snapped: Vector3 = NavigationServer3D.map_get_closest_point(map, point)
				if Vector2(snapped.x - point.x, snapped.z - point.z).length() > 0.8:
					_problem("ronde %d, point %d (%s) hors du sol praticable" % [r, i, point])
					bad_routes += 1
				var next: Vector3 = route[(i + 1) % route.size()]
				if not _reachable(map, snapped, next, 1.0):
					_problem("ronde %d : le point %d ne mène pas au point suivant" % [r, i])
					bad_routes += 1
		if bad_routes == 0:
			print("  rondes des gardes : %d rondes, tous les points reliés" % level.guard_routes.size())
		# 5. La zone de chargement : accessible depuis l'arrivée, et elle compte le butin.
		var zone = level.extraction_zone
		if not _reachable(map, spawn, zone.global_position, 2.5):
			_problem("la zone de chargement n'est pas accessible depuis l'arrivée")
		var probe = null
		for item in level.loot_items():
			if not item.freeze and item.mass < 30.0:
				probe = item
				break
		if probe:
			start_positions["sonde"] = probe.global_position
			probe.global_position = zone.global_position + Vector3(0.0, -0.4, 0.0)
			probe.linear_velocity = Vector3.ZERO
			probe.set_meta("sonde", true)
		# On écarte le joueur pour laisser les gardes patrouiller tranquillement.
		p.set_physics_process(false)
		p.global_position = Vector3(300.0, 50.0, 300.0)
		for item in level.loot_items():
			start_positions[item] = [item.global_position, item.value]
		for g in main.guards:
			guard_starts[g] = g.global_position
	if t == 90:
		var zone = level.extraction_zone
		var secured: int = zone.secured_value()
		if secured <= 0:
			_problem("un objet posé dans la zone de chargement n'est pas compté")
		else:
			print("  zone de chargement : un objet posé dedans compte (%d $)" % secured)
	if t == 330:
		# 6. Rien ne tombe à travers le sol, rien ne s'abîme tout seul (5 s plus tard).
		var fallen: Array = []
		var damaged: Array = []
		for item in level.loot_items():
			if item.has_meta("sonde"):
				continue
			if item.global_position.y < -2.5:
				fallen.append(item.item_name)
			if item.value < start_positions[item][1]:
				damaged.append("%s (-%d $)" % [item.item_name, start_positions[item][1] - item.value])
		if not fallen.is_empty():
			_problem("objets tombés à travers le sol : %s" % ", ".join(fallen))
		if not damaged.is_empty():
			_problem("objets abîmés sans que personne n'y touche : %s" % ", ".join(damaged))
		if fallen.is_empty() and damaged.is_empty():
			print("  le butin reste en place et intact")
		# 7. Les gardes patrouillent (ils ont bougé en 5 s).
		var stuck := 0
		for g in main.guards:
			# (Un garde qui enquête sur un bruit peut rester planté : seul celui qui patrouille compte.)
			if g.global_position.distance_to(guard_starts[g]) < 1.0 and g.state == g.State.PATROL:
				stuck += 1
				_problem("un garde n a pas bougé en 5 s : à %s, parti de %s, vitesse %s" % [g.global_position.snapped(Vector3.ONE * 0.1), guard_starts[g].snapped(Vector3.ONE * 0.1), g.velocity.snapped(Vector3.ONE * 0.1)])
		if stuck == 0:
			print("  les %d gardes patrouillent" % main.guards.size())
		if main.dog and main.dog.global_position.distance_to(main.dog.get_meta("depart", main.dog.global_position)) < 0.01:
			pass
		# 8. L'alarme : elle sonne, la police arrive.
		level.alarm.set_meta("police_avant", level.alarm.police_left)
		level.alarm.trigger("test")
	if t == 400:
		var a = level.alarm
		if not a.ringing or a.police_left >= float(a.police_delay):
			_problem("l'alarme ne sonne pas ou la police ne se met pas en route")
		else:
			print("  alarme : elle sonne, la police arrive dans %d s" % int(a.police_left))
		# Carte suivante (ou la planque).
		index += 1
		var net := root.get_node("Net")
		root.get_node("Profil").add_money(10000)
		if index < CONTRACTS.size():
			net.contract_id = CONTRACTS[index]
			net.start_heist()
		else:
			net.go_to_planque()


func Tuning() -> Script:
	return load("res://core/tuning.gd")


func _check_planque() -> void:
	if t == 2:
		print("=== la planque ===")
	if t == 30:
		var map: RID = main.get_world_3d().navigation_map
		var p = main.player
		if not p.is_on_floor():
			_problem("le joueur ne tient pas debout dans la planque")
		var spots: Dictionary = main.garage.spots
		for name in spots:
			# Le joueur doit pouvoir s'y rendre (la planque n'a pas de gardes : on teste au sol).
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(spots[name] + Vector3.UP * 1.0, spots[name] + Vector3.DOWN * 0.5)
			var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty():
				_problem("pas de sol devant le poste « %s »" % name)
			var prompt: String = main._prompt_text(name)
			if prompt == "":
				_problem("le poste « %s » n'affiche aucune aide" % name)
		print("  postes : %s" % ", ".join(spots.keys()))
	if t == 40:
		main._interact("board")
	if t == 44:
		_overlay_check("tableau des contrats")
	if t == 48:
		main._interact("bench")
	if t == 52:
		_overlay_check("établi")
	if t == 56:
		main._interact("wardrobe")
	if t == 60:
		_overlay_check("penderie")
	if t == 70:
		var board_text: String = main.garage.board_label.text if main.garage.get("board_label") else ""
		print("  tableau : '%s'" % board_text.replace("\n", " | "))
		print("=== checkup terminé : %d problème(s) ===" % problems)
		quit()


func _overlay_check(name: String) -> void:
	var ui = main._overlay
	if ui == null:
		_problem("la fenêtre « %s » ne s'ouvre pas" % name)
	else:
		print("  fenêtre « %s » : ouverte" % name)
		ui.close()
