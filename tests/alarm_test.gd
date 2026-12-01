extends SceneTree
# Test de l'alarme, en deux parties (la scène est rechargée entre les deux).

var main: Node
var frame := 0
var part := 1
var t := 0
var seen_alert := ""

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _st(g) -> String:
	return ["PATROUILLE", "ENQUETE", "POURSUITE", "ASSOMME", "COURT_A_L_ALARME"][g.state]

func _hold(g, pos: Vector3, yaw: float) -> void:
	var r: Array[Vector3] = [pos]
	g.route = r
	g._route_index = 0
	g.global_position = pos
	g.rotation.y = yaw
	g._start_patrol()

func _physics_process(_delta: float) -> bool:
	frame += 1
	if current_scene != main:
		main = current_scene
		part = 2
		t = 0
		print("--- partie 2")
	t += 1
	var a = main.level.alarm
	var p = main.player
	var g0 = main.guards[0]
	var g1 = main.guards[1]
	if part == 1:
		if t == 5:
			print("debut : arme=", a.armed, " sonne=", a.ringing, " aube dans ", int(a.quiet_left), " s ; HUD '", main.hud.timer_label.text, "'")
			p.set_physics_process(false)
			_hold(g1, Vector3(20, 0.1, -12), 0.0)
			_hold(g0, Vector3(-2, 0.1, 4.5), 0.0)
			p.global_position = Vector3(-2, 0.1, 1.0) # bien en vue
		if t > 5 and main.hud.alert_label.visible and seen_alert == "":
			seen_alert = main.hud.alert_label.text
		if t == 60:
			print("garde : ", _st(g0), " ; alerte HUD vue : '", seen_alert, "'")
			p.global_position = Vector3(0, 0.1, 30) # le joueur s'éloigne
		if t == 300:
			print("apres la course du garde : sonne=", a.ringing, " raison=", a.reason, " garde=", _st(g0), " ; HUD '", main.hud.timer_label.text, "'")
			print("annonce : '", main.hud.flash_label.text.replace("\n", " / "), "'")
			root.get_node("Net").start_heist() # Un nouveau casse, pour la deuxième partie du test.
	elif part == 2:
		if t == 5:
			p.set_physics_process(false)
			_hold(g1, Vector3(20, 0.1, -12), 0.0)
			_hold(g0, Vector3(-2, 0.1, 4.5), 0.0)
			p.global_position = Vector3(-2, 0.1, 1.0)
		# 1) Le garde court à l'alarme : on l'assomme en route.
		if t > 5 and t < 120 and g0.state == g0.State.RAISE_ALARM:
			g0.take_hit(100.0)
			p.global_position = Vector3(0, 0.1, 30)
			print("[", t, "] garde assomme en route vers l'alarme")
		if t == 150:
			print("garde assomme : sonne=", a.ringing, " (attendu false)")
			# 2) Sabotage du boîtier.
			p.global_position = a.guard_spot()
			Input.action_press("interact")
			p.set_physics_process(true)
		if t == 150 + 130:
			print("sabotage a mi-chemin : ", int(a.sabotage * 100), " % ; conseil '", main.hud.hint_label.text, "'")
		if t == 150 + 260:
			Input.action_release("interact")
			print("apres 4,3 s : arme=", a.armed, " ; annonce '", main.hud.flash_label.text.replace("\n", " / "), "'")
			# 3) La vitre casse : plus d'alarme.
			main.level.get_node("BaieVitree").take_hit(100.0)
		if t == 430:
			print("vitre cassee, alarme coupee : sonne=", a.ringing, " (attendu false)")
			# 4) Un garde repère le joueur : il poursuit directement.
			p.set_physics_process(false)
			_hold(g1, Vector3(1.0, 0.1, 4.5), 0.0)
			p.global_position = Vector3(1.0, 0.1, 1.0)
		if t == 480:
			print("garde qui voit le joueur, alarme coupee : ", _st(g1))
			p.global_position = Vector3(0, 0.1, 30)
			_hold(g1, Vector3(20, 0.1, -12), 0.0)
			# 5) L'aube : le voisin appelle la police, même alarme coupée.
			a.quiet_left = 0.3
		if t == 560:
			print("aube : sonne=", a.ringing, " raison=", a.reason, " ; annonce '", main.hud.flash_label.text.replace("\n", " / "), "'")
			a.police_left = 6.5
		if t == 600:
			print("voiture de police : ", a._police_car != null, " a ", a._police_car.global_position.snapped(Vector3.ONE * 0.1) if a._police_car else Vector3.ZERO)
		if t == 1000:
			print("fin=", main.finished, " : ", main.hud.end_label.text.replace("\n", " / "))
			quit()
	return false
