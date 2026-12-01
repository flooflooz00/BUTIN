extends SceneTree
# Test de la bijouterie : carte, gardien, vitrine à briser, bijoux dans le sac, départ.

var main: Node
var frame := 0
var guard_start := Vector3.ZERO

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = "bijouterie"
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _aim(target: Vector3) -> void:
	var p = main.player
	var to: Vector3 = target - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _physics_process(_delta: float) -> bool:
	frame += 1
	var p = main.player
	var level = main.level
	var case0 = level.get_node("Vitrine_0")
	var ring = level.loot_items()[0]
	if frame == 5:
		guard_start = main.guards[0].global_position
		var map: RID = main.get_world_3d().navigation_map
		var path := NavigationServer3D.map_get_path(map, level.player_spawn, Vector3(0.0, 0.1, 5.4), true)
		var end: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
		print("bijouterie : %d objets, %d garde(s), chien=%s ; contrat '%s'" % [level.loot_items().size(), main.guards.size(), main.dog != null, main.contract["name"]])
		print("chemin rue -> salle d'exposition : %d points, fin %s (par la ruelle et la porte de derriere)" % [path.size(), end.snapped(Vector3.ONE * 0.1)])
	if frame == 240:
		print("le gardien patrouille : a bouge de %.1f m" % main.guards[0].global_position.distance_to(guard_start))
		main.guards[0].set_physics_process(false)
		main.guards[0].global_position = Vector3(-4.0, 0.1, -1.0)
		p.set_physics_process(false)
		p.global_position = case0.global_position + Vector3(0.0, 0.05, -1.0)
	if frame == 245:
		_aim(ring.global_position)
		p.ray.force_raycast_update()
		var hit = p.ray.get_collider()
		print("a travers la vitre, je vise : %s (attendu : la vitre, pas la bague)" % (hit.get("item_name") if hit and hit.get("item_name") else "la vitre"))
		p._try_grab()
		print("  sac : %d" % p.bag.size())
		p.set_physics_process(true)
		Input.action_press("interact")
	if frame == 280:
		print("indice : '%s'" % main.hud.hint_label.text)
	if frame == 345:
		Input.action_release("interact")
		print("vitrine brisee : %s ; alarme : sonne=%s raison=%s" % [case0.broken, level.alarm.ringing, level.alarm.reason])
		p.set_physics_process(false)
	if frame == 350:
		for item in [level.loot_items()[0], level.loot_items()[1]]:
			_aim(item.global_position)
			p.ray.force_raycast_update()
			p._try_grab()
		print("bijoux dans le sac : %d ; HUD '%s'" % [p.bag.size(), main.hud.secured_label.text.replace("\n", " / ")])
	if frame == 360:
		p.global_position = level.extraction_zone.global_position + Vector3(0.0, -0.9, 0.0)
	if frame == 370:
		main._host_extract()
	if frame == 600:
		print("fin : %s" % main.hud.end_label.text.replace("\n", " / "))
		print("details : %s" % main.hud.details_label.text.replace("\n", " / "))
		quit()
	return false
