extends SceneTree
# Test réseau, côté HÔTE (à lancer en même temps que net_client.gd).

var main: Node
var net: Node
var frame := 0
var g := -1        # images depuis le début de la partie en cours
var games := 0     # nombre de parties lancées
var started := false
var relaunch_at := -1

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	net = root.get_node("Net")
	main = load("res://scenes/planque.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _log(t: String) -> void:
	print("[HOTE g%d] %s" % [g, t])

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 10:
		net.my_name = "Hote"
		print("[HOTE] heberge : ", net.host_game())
	if not started and net.players.size() >= 2:
		started = true
		print("[HOTE] salon : ", net.players.values())
		net.start_heist()
	# Détecte le changement de scène : un casse (Main) ou le retour à la planque.
	if current_scene != null and current_scene != main:
		main = current_scene
		if main.name == "Main":
			games += 1
			g = 0
			print("[HOTE] partie %d chargee" % games)
		else:
			g = -1
			print("[HOTE] retour a la planque")
			relaunch_at = frame + 60
	if frame == relaunch_at:
		net.start_heist() # La bande repart pour un deuxième casse.
	if g < 0:
		return frame > 3000
	g += 1
	if games == 1:
		_game1()
	elif games == 2:
		_game2()
	return frame > 3000

func _game1() -> void:
	if g == 30:
		_log("joueurs=%s locaux=%s invites prets=%s" % [main.players.keys(), main.player.name, main._ready_peers])
		for i in main.guards.size():
			var gd = main.guards[i]
			gd.global_position = Vector3(20.0 + i * 3.0, 0.1, -12.0) # Les gardes ne gênent pas le test.
			gd.set_physics_process(false)
	var puppet = main.players.get(_client_id())
	if g == 120:
		_log("pantin de l'invite a %s (attendu ~ (3, 0.1, 9))" % puppet.global_position.snapped(Vector3.ONE * 0.01))
	if g == 75:
		_log("l'invite tient : %s" % (puppet.held.get("item_name") if puppet.held else "rien"))
	if g >= 150 and g <= 320 and g % 20 == 0:
		var c = main.level.loot_items()[4]
		_log("pantin %s visee %s console %s vit %.2f tenue %s" % [puppet.global_position.snapped(Vector3.ONE * 0.01),
			puppet.hold_target().snapped(Vector3.ONE * 0.01), c.global_position.snapped(Vector3.ONE * 0.01), c.linear_velocity.length(), puppet.held == c])
	if g == 325:
		var console = main.level.loot_items()[4]
		_log("console chez l'hote : %s ; dans la zone : %s ; valeur %d" % [console.global_position.snapped(Vector3.ONE * 0.01),
			main.level.extraction_zone.secured_items().has(console), console.current_value()])
	if g == 330:
		_log("sac de l'invite vu par l'hote : %s ; montre rangee : %s" % [puppet.bag, main.level.loot_items()[1].stowed])
	# Porter le coffre-fort à deux.
	var safe = main.level.loot_items()[7]
	if g == 330:
		main.player.global_position = Vector3(-2.6, 0.1, -3.85)
		main.player.rotation.y = atan2(-0.6, 1.6) # tourné vers le coffre
		main.player.camera.rotation.x = -0.59
	if g == 340:
		main.player.ray.force_raycast_update()
		main.player._try_grab()
	if g == 353:
		safe.set_meta("depart", safe.global_position)
		_log("%s : porteurs=%d (hote tient=%s, invite tient=%s)" % [safe.item_name, main.player.carriers,
			main.player.held == safe, puppet.held == safe])
	if g == 355:
		Input.action_press("move_back")
	if g == 395:
		Input.action_release("move_back")
		var moved: float = safe.global_position.distance_to(safe.get_meta("depart"))
		_log("coffre deplace de %.2f m en 2/3 s (seul : ~1,3 m ; a deux : ~2,7 m)" % moved)
	if g == 400:
		main.player.release_requested.emit()
	if g == 405:
		main.level.alarm.trigger("garde")
	if g == 410:
		main.player.global_position = Vector3(0.5, 0.1, 12.25) # l'hôte file à la camionnette
	if g == 430:
		# Un garde arrive sur l'invité et l'attrape.
		var gd = main.guards[1]
		gd.global_position = puppet.global_position + Vector3(0.6, 0, 0)
		gd.set_physics_process(true)
		gd._start_chase(puppet)
	if g == 490:
		main.guards[1].set_physics_process(false)
		main.guards[1].global_position = Vector3(25, 0.1, -15)
		_log("invite attrape (vu par l'hote) : %s ; joueurs libres : %d ; sac de l'invite : %s" % [puppet.caught, main._free_players().size(), puppet.bag])
		# L'hôte va libérer l'invité, derrière le fourgon de sécurité.
		main.player.global_position = main.level.security_van_door
		Input.action_press("interact")
	if g == 540:
		_log("liberation : indice '%s'" % main.hud.hint_label.text)
	if g == 700:
		Input.action_release("interact")
		_log("apres 3,5 s : invite attrape=%s" % puppet.caught)
		main.player.global_position = Vector3(1.5, 0.1, 11.2) # tout le monde à la camionnette
	if g == 760:
		_log("indice HUD : '%s'" % main._extract_hint())
		main._host_extract()
	if g == 960:
		_log("fin=%s : %s" % [main.finished, main.hud.end_label.text.replace("\n", " / ")])
		_log("details : %s" % main.hud.details_label.text.replace("\n", " / "))
	if g == 1040:
		main._restart()

func _game2() -> void:
	if g == 60:
		_log("partie 2 : joueurs=%s invites prets=%s" % [main.players.keys(), main._ready_peers])
	if g == 200:
		_log("apres depart de l'invite : joueurs=%s salon=%s" % [main.players.keys(), net.players.values()])
		quit()

func _client_id() -> int:
	for id in main.players:
		if id != 1:
			return id
	return -1
