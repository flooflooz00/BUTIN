extends SceneTree
# Test réseau de la balance, côté INVITÉ (qui est la balance). À lancer avec net_balance_host.gd.

var main: Node
var net: Node
var frame := 0
var g := -1

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	net = root.get_node("Net")
	main = load("res://scenes/planque.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _log(t: String) -> void:
	print("[INVITE g%d] %s" % [g, t])

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 60:
		net.my_name = "Invite"
		net.join_game("127.0.0.1")
	if current_scene != null and current_scene != main:
		main = current_scene
		g = 0 if main.name == "Main" else -1
	if g < 0:
		return frame > 4000
	g += 1
	var roles = main.roles
	var p = main.player
	if g == 40:
		_log("mon role=%s ; objectif %d $ ; texte '%s'" % [roles.my_role, roles.objective, roles.role_text().replace("\n", " | ")])
		_log("annonce : '%s'" % main.hud.flash_label.text.replace("\n", " / "))
	if g == 60:
		roles._use_power("trap", 4) # Piège la console.
	if g == 100:
		roles._use_power("sms", -1)
	if g == 101:
		roles._use_power("sms", -1) # Deuxième essai : refusé (usage unique).
	if g == 140:
		p.global_position = Vector3(-1.5, 0.1, 11.2) # près de la camionnette
	if g == 150:
		roles._use_power("sabotage", -1)
		_log("pouvoirs : '%s'" % roles.role_text().replace("\n", " | "))
	if g == 260:
		_log("indice : '%s'" % main.hud.secured_label.text.replace("\n", " / "))
	if g == 1080:
		_log("vote ouvert chez moi : %s" % (roles._vote_ui != null))
	if g == 1090:
		roles._send_vote(0) # La balance vote « Personne ».
	if g == 1190:
		_log("fin=%s : %s" % [main.finished, main.hud.end_label.text.replace("\n", " / ")])
		_log("details : %s" % main.hud.details_label.text.replace("\n", " / "))
		quit()
	return frame > 4000
