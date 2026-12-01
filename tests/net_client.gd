extends SceneTree
# Test réseau, côté INVITÉ (à lancer en même temps que net_host.gd).

var main: Node
var net: Node
var frame := 0
var g := -1
var games := 0
var console: Node3D
var left := false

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
		print("[INVITE] rejoint : ", net.join_game("127.0.0.1"))
	if frame == 150:
		print("[INVITE] salon vu par l'invite : ", net.players.values(), " en ligne=", net.is_online())
	if current_scene != null and current_scene != main:
		main = current_scene
		if main.name == "Main":
			games += 1
			g = 0
			print("[INVITE] scene %d chargee (en ligne=%s)" % [games, net.is_online()])
		else:
			g = -1
			print("[INVITE] planque chargee (en ligne=%s)" % net.is_online())
			if left:
				# (L'écran titre met le jeu en pause : on vérifie tout de suite.)
				print("[INVITE g30] retour au titre : en ligne=%s menu visible=%s" % [net.is_online(), main.menu.visible])
				quit()
	if g < 0:
		return frame > 3000
	g += 1
	if games == 1:
		_game1()
	elif games == 2:
		_game2()
	return frame > 3000

func _game1() -> void:
	var p = main.player
	if g == 30:
		_log("joueurs=%s local=%s pantin hote=%s" % [main.players.keys(), p.name, main.players[1].name])
	if g == 40:
		p.global_position = Vector3(3.0, 0.1, 9.0)
	if g == 60:
		console = main.level.loot_items()[4]
		p.global_position = Vector3(console.global_position.x, 0.1, console.global_position.z + 1.6)
		p.rotation.y = 0.0
		p.camera.rotation.x = -0.59
	if g == 66:
		p.ray.force_raycast_update()
		var c = p.ray.get_collider()
		_log("je vise : %s %s a %s ; moi a %s cam %s" % [c, c.name if c else "", p.ray.get_collision_point(), p.global_position, p.camera.global_position])
		p._try_grab()
	if g == 75:
		_log("je tiens (selon l'hote) : %s" % (p.held.get("item_name") if p.held else "rien"))
	if g > 80 and g < 290:
		var pl: Vector3 = p.global_position
		var goal := Vector3(5.4, pl.y, 4.6)
		if g >= 100:
			goal = Vector3(0, pl.y, 4.6)
		if g >= 180:
			goal = Vector3(0, pl.y, 11.0)
		var step := (goal - pl).limit_length(0.07)
		if step.length() > 0.01:
			p.rotation.y = atan2(-step.x, -step.z)
		p.camera.rotation.x = -0.3
		p.global_position = pl + step
	if g == 318:
		_log("console chez l'invite : %s ; figee=%s" % [console.global_position.snapped(Vector3.ONE * 0.01), console.freeze])
		_log("pantin de l'hote vu a : %s" % main.players[1].global_position.snapped(Vector3.ONE * 0.01))
		p.release_requested.emit()
	# Ranger la montre dans le sac.
	if g == 320:
		var watch = main.level.loot_items()[1]
		p.global_position = Vector3(watch.global_position.x, 0.1, watch.global_position.z + 1.0)
		p.rotation.y = 0.0
		p.camera.rotation.x = atan2(watch.global_position.y - 1.65, 1.0)
	if g == 323:
		# Vise la montre depuis là où le joueur est vraiment (le fauteuil a pu le pousser).
		var w: Vector3 = main.level.loot_items()[1].global_position
		var to: Vector3 = w - p.camera.global_position
		p.rotation.y = atan2(-to.x, -to.z)
		p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	if g == 324:
		p.ray.force_raycast_update()
		var hit = p.ray.get_collider()
		_log("vise %s ; montre a %s ; moi a %s" % [hit.name if hit else "rien", main.level.loot_items()[1].global_position, p.global_position])
		p._try_grab()
	if g == 329:
		_log("sac de l'invite : %s ; montre cachee chez l'invite : %s" % [p.bag, not main.level.loot_items()[1].visible])
	# Porter le coffre-fort à deux.
	if g == 330:
		p.global_position = Vector3(-1.4, 0.1, -3.85)
		p.rotation.y = atan2(0.6, 1.6) # tourné vers le coffre
		p.camera.rotation.x = -0.59
	if g == 340:
		p.ray.force_raycast_update()
		p._try_grab()
	if g == 350:
		_log("coffre : je tiens %s, porteurs=%d" % [p.held.get("item_name") if p.held else "rien", p.carriers])
	if g == 355:
		Input.action_press("move_back")
	if g == 395:
		Input.action_release("move_back")
	if g == 400:
		p.release_requested.emit()
	if g == 425:
		var al = main.level.alarm
		_log("alarme chez l'invite : sonne=%s raison=%s police dans %d s sirene=%s ; HUD '%s' ; annonce '%s'" % [al.ringing, al.reason, int(al.police_left), al._siren_sound.playing, main.hud.timer_label.text, main.hud.flash_label.text.replace("\n", " / ")])
	if g == 480:
		_log("attrape=%s ; statut='%s' ; je regarde : %s" % [p.caught, main.hud.status_label.text.replace("\n", " "),
			main._spectated.name if main._spectated else "moi"])
	if g == 720:
		_log("libere ? attrape=%s ; camera a moi=%s ; annonce '%s' ; je suis a %s" % [p.caught, p.camera.current,
			main.hud.flash_label.text, p.global_position.snapped(Vector3.ONE * 0.1)])
		p.global_position = Vector3(-1.5, 0.1, 11.2) # je file à la camionnette
	if g == 965:
		_log("fin=%s : %s" % [main.finished, main.hud.end_label.text.replace("\n", " / ")])
		_log("details : %s" % main.hud.details_label.text.replace("\n", " / "))


func _game2() -> void:
	if g == 60:
		_log("partie 2 : joueurs=%s attrape=%s" % [main.players.keys(), main.player.caught])
	if g == 100:
		left = true
		main._leave()
