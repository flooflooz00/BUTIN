extends SceneTree
# Test de la planque : achats, effets de l'équipement en partie, part versée dans le magot.

var main: Node
var profil: Node
var frame := 0
var step_noises: Array = []

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	profil = root.get_node("Profil")
	# Un profil de départ : 3000 $, rien d'acheté.
	profil.money = 3000
	profil.owned = []
	profil.save()
	print("achat pince (1000 $) : ", profil.buy("pince"), " -> magot ", profil.money)
	print("achat diable (2500 $) avec ", profil.money, " $ : ", profil.buy("diable"), " (attendu false)")
	# On s'offre le reste pour tester les effets.
	profil.owned.append_array(["chaussures", "camionnette"])
	profil.save()
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _physics_process(_delta: float) -> bool:
	frame += 1
	var p = main.player
	var a = main.level.alarm
	if frame == 3:
		for g in main.guards:
			g.set_physics_process(false)
			g.global_position = Vector3(25, 0.1, -15)
		main.dog.set_physics_process(false)
		main.dog.global_position = Vector3(-25, 0.1, -15)
		var shape = main.level.extraction_zone.get_child(0).shape
		print("zone de chargement (grande camionnette) : ", shape.size)
		root.get_node("NoiseBus").noise_made.connect(func(_pos, loudness): step_noises.append(loudness))
		# Marche normale : avec les chaussures, les pas sont plus discrets.
		p.global_position = Vector3(0, 0.1, 9)
		Input.action_press("move_forward")
	if frame == 90:
		Input.action_release("move_forward")
		print("bruit des pas (chaussures silencieuses) : ", step_noises, " (sans : 0.25)")
		# Pince coupante : le sabotage prend 2 s au lieu de 4.
		p.global_position = a.guard_spot()
		Input.action_press("interact")
	if frame == 90 + 132:
		Input.action_release("interact")
		print("apres 2,2 s de sabotage avec la pince : alarme armee=", a.armed, " (attendu false)")
		# Un casse rapide : la console dans la zone, et on part.
		var console = main.level.loot_items()[4]
		console.global_position = Vector3(1.0, 0.6, 12.0)
		p.global_position = Vector3(-1.0, 0.1, 12.0)
	if frame == 260:
		main._host_extract()
	if frame == 500:
		print("fin : ", main.hud.end_label.text.replace("\n", " / "))
		print("details : ", main.hud.details_label.text.replace("\n", " / "))
		profil.load_profile()
		print("magot sauvegarde : ", profil.money, " $ ; equipement : ", profil.owned)
		quit()
	return false
