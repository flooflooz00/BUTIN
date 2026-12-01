extends SceneTree
# Test réseau de la balance, côté HÔTE (à lancer en même temps que net_balance_client.gd).
# La balance est forcée dès 2 joueurs, et c'est l'invité.

var main: Node
var net: Node
var frame := 0
var g := -1
var started := false
var trap_noises := 0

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
		Engine.set_meta("balance_min", 2)
		Engine.set_meta("balance_force_guest", true)
		net.my_name = "Hote"
		net.host_game()
	if not started and net.players.size() >= 2:
		started = true
		net.start_heist()
	if current_scene != null and current_scene != main:
		main = current_scene
		g = 0 if main.name == "Main" else -1
	if g < 0:
		return frame > 4000
	g += 1
	var roles = main.roles
	var console = main.level.loot_items()[4]
	if g == 30:
		for i in main.guards.size():
			main.guards[i].global_position = Vector3(25.0 + i * 3.0, 0.1, -15.0)
			main.guards[i].set_physics_process(false)
		main.dog.global_position = Vector3(-25, 0.1, -15)
		main.dog.set_physics_process(false)
		_log("partie avec balance=%s ; balance = %s ; mon role=%s ; objectif %d $" % [roles.with_balance,
			net.player_name(roles.balance_id), roles.my_role, roles.objective])
		root.get_node("NoiseBus").noise_made.connect(func(pos, _l):
			if pos.distance_to(console.global_position) < 1.0:
				trap_noises += 1)
	if g == 80:
		_log("console piegee : %s" % console.trapped)
		# L'hôte prend la console et la promène : elle doit biper.
		main.player.global_position = Vector3(console.global_position.x, 0.1, console.global_position.z + 1.6)
		main.player.rotation.y = 0.0
		main.player.camera.rotation.x = -0.59
	if g == 85:
		main.player.ray.force_raycast_update()
		main.player._try_grab()
	if g > 90 and g < 150:
		main.player.global_position += Vector3(0.0, 0.0, 0.02)
	if g == 150:
		_log("bips de la console piegee pendant 1 s : %d" % trap_noises)
		main.player.release_requested.emit()
	if g == 160:
		_log("SMS de la balance : la police sera prevenue dans %d s" % int(roles._sms_timer))
	if g == 200:
		_log("camionnette sabotee : %s" % roles.van_sabotaged)
		main.player.global_position = Vector3(1.5, 0.1, 11.2)
	if g == 230:
		main._host_extract()
		_log("depart dans %.1f s (3 + 10 de sabotage)" % main.departure_left)
	if g == 1100:
		_log("vote ouvert : %s" % (roles._vote_ui != null or main.finished))
		var guest := 0
		for id in main.players:
			if id != 1:
				guest = id
		roles._send_vote(guest) # L'hôte accuse l'invité.
	if g == 1230:
		_log("fin=%s : %s" % [main.finished, main.hud.end_label.text.replace("\n", " / ")])
		_log("details : %s" % main.hud.details_label.text.replace("\n", " / "))
		quit()
	return frame > 4000
