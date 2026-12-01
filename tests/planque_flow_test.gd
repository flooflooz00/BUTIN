extends SceneTree
# Test du parcours complet en solo : planque -> tableau -> établi -> camionnette -> casse -> retour.

var scene: Node
var frame := 0
var saved_money := 0
var step := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	var profil = root.get_node("Profil")
	profil.money = 2000
	profil.owned = []
	profil.best_heist = 0
	profil.heists_won = 0
	profil.total_earned = 0
	profil.save()
	Engine.set_meta("skip_title", true)
	scene = load("res://scenes/planque.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene

func _physics_process(_delta: float) -> bool:
	frame += 1
	if current_scene != scene:
		scene = current_scene
		step += 1
		frame = 0
		print("--- scene chargee : ", scene.name)
	if scene == null:
		return false
	if step == 0:
		_planque()
	elif step == 1:
		_heist()
	elif step == 2:
		if frame == 20:
			var g = scene.garage
			print("retour a la planque : trophees '", g.trophy_label.text.replace("\n", " | "), "'")
			print("magot : ", root.get_node("Profil").money)
			quit()
	return frame > 3000

func _planque() -> void:
	var p = scene.player
	if frame == 10:
		print("planque : joueurs=", scene.players.size(), " ; tableau '", scene.garage.board_label.text.replace("\n", " | "), "'")
		p.global_position = scene.garage.spots["board"]
	if frame == 12:
		print("pres du tableau : '", scene._prompt.text, "'")
		scene._interact("board")
		print("fenetre ouverte : ", scene._overlay != null, " ; joueur fige : ", not p.is_physics_processing())
	if frame == 20:
		scene._overlay.close()
		p.global_position = scene.garage.spots["bench"]
	if frame == 22:
		scene._interact("bench")
	if frame == 24:
		# On achète la pince à l'établi (1000 $).
		var ok = root.get_node("Profil").buy("pince")
		scene._overlay.bought.emit()
		scene._overlay.close()
		var slot = scene.garage._equipment_slots["pince"]
		print("achat pince : ", ok, " ; pince exposee sur l'etagere : ", slot.get_node("Modele").visible)
		# Le musée coûte 3000 $ d'entrée : avec 100 $ en poche, c'est refusé.
		saved_money = root.get_node("Profil").money
		root.get_node("Profil").money = 100
		Net().set_contract("musee")
	if frame == 26:
		p.global_position = scene.garage.spots["van"]
		scene._interact("van")
		print("musee (100 $ en poche) : '", scene._flash.text, "' ; scene=", current_scene.name)
		root.get_node("Profil").money = saved_money
		Net().set_contract("villa")
	if frame == 30:
		scene._interact("van") # En route !

func _heist() -> void:
	if frame == 30:
		print("casse : carte=", scene.level.name, " ; contrat=", scene.contract["name"], " ; calme ", int(scene.level.alarm.quiet_left), " s ; objectif ", scene.roles.objective)
		var console = scene.level.loot_items()[4]
		console.global_position = scene.level.extraction_zone.global_position + Vector3(1.0, -0.4, 0.0)
		scene.player.global_position = scene.level.extraction_zone.global_position + Vector3(-1.0, -0.9, 0.0)
	if frame == 60:
		scene._host_extract()
	if frame == 300:
		print("fin : ", scene.hud.end_label.text.replace("\n", " / "), " ; ", scene.hud.details_label.text.split("\n")[-1])
		scene._restart() # Entrée : retour à la planque.

func Net() -> Node:
	return root.get_node("Net")
