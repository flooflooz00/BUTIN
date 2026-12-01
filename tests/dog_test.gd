extends SceneTree
# Test du chien de garde.

var main: Node
var frame := 0
var start_pos := Vector3.ZERO
var barks := 0
var guard_heard := false

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _st(d) -> String:
	return ["PROMENADE", "ALERTE", "DISTRAIT", "MORSURE"][d.state]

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
	var d = main.dog
	if frame == 3:
		_hold(main.guards[0], Vector3(25, 0.1, -15), 0.0)
		_hold(main.guards[2], Vector3(25, 3.3, -15), 0.0)
		_hold(main.guards[1], Vector3(-6.0, 0.1, 18.0), PI) # dos tourné, à 8 m de la scène
		p.set_physics_process(false)
		p.global_position = Vector3(0, 40, 30) # hors de portée
		start_pos = d.global_position
		root.get_node("NoiseBus").noise_made.connect(func(_pos, _l): barks += 1)
	if frame == 300:
		print("promenade : a bouge de ", snappedf(d.global_position.distance_to(start_pos), 0.1), " m ; etat ", _st(d))
		# Le chien est posé dans le jardin, le joueur bien en vue devant lui.
		d.global_position = Vector3(-8.0, 0.1, 10.0)
		d.rotation.y = deg_to_rad(-90.0) # regarde vers l'est (+X)
		d._start_roam()
		d._path = PackedVector3Array()
		d._destination = d.global_position
		p.global_position = Vector3(-2.5, 0.1, 10.0)
	if frame == 300 + 90:
		print("joueur en vue a 5,5 m : chien ", _st(d), " ; aboiements entendus : ", barks, " ; garde du jardin : ", ["PATROUILLE", "ENQUETE", "POURSUITE", "ASSOMME", "COURT_A_L_ALARME"][main.guards[1].state])
		print("  alerte HUD : '", main.hud.alert_label.text, "'")
		# Le joueur sprinte vers l'est.
		p.set_physics_process(true)
		p.rotation.y = deg_to_rad(-90.0)
		Input.action_press("sprint")
		Input.action_press("move_forward")
	if frame > 390 and frame < 700 and d.state == d.State.BITE and p.bitten_time > 0.0 and not guard_heard:
		guard_heard = true
		print("[", frame, "] mordu ! joueur a ", p.global_position.snapped(Vector3.ONE * 0.1), " ralenti ", snappedf(p.bitten_time, 0.1), " s")
		print("  alerte HUD : '", main.hud.alert_label.text, "'")
	if frame == 700:
		Input.action_release("sprint")
		Input.action_release("move_forward")
		print("apres la fuite : chien ", _st(d), " ; mordu=", guard_heard)
		# On lance un objet près de lui.
		var console = main.level.loot_items()[4]
		console.global_position = d.global_position + Vector3(3.0, 1.5, 2.0)
		console.linear_velocity = Vector3(4.0, 1.0, 3.0)
		p.set_physics_process(false)
		p.global_position = Vector3(0, 40, 30)
	if frame == 730:
		print("objet lance : chien ", _st(d))
	if frame == 1200:
		print("6 s plus tard : chien ", _st(d))
		# Le flair : joueur accroupi, caché, juste derrière lui.
		_hold(main.guards[1], Vector3(25, 0.1, 20), 0.0)
		d.global_position = Vector3(-8.0, 0.1, 10.0)
		d.rotation.y = deg_to_rad(-90.0)
		d._start_roam()
		d._path = PackedVector3Array()
		d._destination = d.global_position
		p.crouching = true
		p.global_position = Vector3(-10.0, 0.1, 10.0) # dans son dos, à 2 m
	if frame == 1260:
		print("joueur accroupi dans son dos a 2 m : chien ", _st(d), " (il le flaire)")
		print("fin de partie ? ", main.finished)
		quit()
	return false
