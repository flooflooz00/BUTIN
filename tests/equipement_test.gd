extends SceneTree
# Test des ventouses (vitrine découpée vite, sans bruit ni alarme) et du brouilleur
# (une caméra met trois fois plus de temps à repérer le joueur).

var main: Node
var t := 0
var part := 1

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = "bijouterie"
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _physics_process(_delta: float) -> bool:
	if current_scene != main:
		main = current_scene
		part += 1
		t = 0
	t += 1
	if part == 1 and t == 1:
		# (Après le chargement du profil, sinon il l'efface.)
		for item in ["ventouses", "brouilleur"]:
			if not root.get_node("Profil").has(item):
				root.get_node("Profil").owned.append(item)
	var level = main.level
	var p = main.player
	if t == 5:
		for g in main.guards:
			g.set_physics_process(false)
			g.global_position = Vector3(40.0, 0.1, 40.0)
	if part == 1:
		var case_node = level.get_node("Vitrine_0")
		if t == 6:
			p.global_position = case_node.global_position + Vector3(0.0, 0.05, 1.0)
			print("indice : '%s'" % case_node.hint_for(p))
			Input.action_press("interact")
		if t == 54:
			print("ventouses : vitrine ouverte en 0,8 s = %s" % case_node.broken)
		if t == 60:
			Input.action_release("interact")
			print("alarme apres la vitrine : %s" % level.alarm.ringing)
			# Au musée, pour les caméras (on paie l'entrée).
			root.get_node("Net").contract_id = "musee"
			root.get_node("Profil").add_money(3000)
			root.get_node("Net").start_heist()
	elif part == 2:
		if t == 6:
			p.set_physics_process(false)
			p.global_position = Vector3(0.0, 0.1, -6.0) # Face à la caméra de la galerie centrale,
			level.get_node("Camera_2").sweep = 0.0 # figée sur lui.
		if t == 96:
			print("brouilleur : alarme apres 1,5 s sous la camera = %s (attendu false ; sans brouilleur : true)" % level.alarm.ringing)
		if t == 160:
			print("brouilleur : alarme apres 2,5 s sous la camera = %s (attendu true)" % level.alarm.ringing)
			var profil := root.get_node("Profil")
			profil.owned.erase("ventouses")
			profil.owned.erase("brouilleur")
			profil.save()
			quit()
	return false
