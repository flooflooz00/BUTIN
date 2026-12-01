extends SceneTree
# Test du sac : on range les petits objets, on part, ils comptent dans le butin.

var main: Node
var frame := 0
var queue := []

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _find(n: String) -> Node3D:
	for c in main.level.loot_items():
		if c.item_name == n:
			return c
	return null

func _aim_at(item: Node3D) -> void:
	var p = main.player
	var target := item.global_position
	var stand := target + (Vector3(0, 0, 1.2) if target.z < 0 else Vector3(0, 0, -1.2))
	stand.y = 0.1
	p.global_position = stand
	var to := target - (stand + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-to.x, -to.z)
	p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())

func _physics_process(_delta: float) -> bool:
	frame += 1
	var p = main.player
	if frame == 3:
		for g in main.guards:
			g.set_physics_process(false)
			g.global_position = Vector3(25, 0.1, -15)
		p.set_physics_process(false)
		queue = ["Montre en or", "Bijoux", "Liasse de billets"]
	# Une prise toutes les 20 images.
	if frame >= 10 and frame % 20 == 10 and not queue.is_empty():
		var item := _find(queue[0])
		_aim_at(item)
	if frame >= 10 and frame % 20 == 15 and not queue.is_empty():
		p.ray.force_raycast_update()
		var aimed = p.ray.get_collider()
		var name_aimed = aimed.get("item_name") if aimed else "rien"
		p._try_grab()
		print("vise ", name_aimed, " -> sac ", p.bag.size(), " objets ; tient ", p.held.get("item_name") if p.held else "rien")
		queue.pop_front()
	if frame == 80:
		var watch := _find("Montre en or")
		print("montre rangee=", watch.stowed, " visible=", watch.visible, " ; HUD '", main.hud.secured_label.text.replace("\n", " / "), "'")
		# Un objet moyen ne va pas dans le sac : on le porte.
		_aim_at(_find("Console de jeu"))
	if frame == 85:
		p.ray.force_raycast_update()
		p._try_grab()
		print("console -> sac ", p.bag.size(), " ; tient ", p.held.get("item_name") if p.held else "rien")
		p.release_requested.emit()
	if frame == 100:
		p.global_position = Vector3(0.5, 0.1, 12.25) # dans la zone
	if frame == 110:
		main._host_extract()
	if frame == 320:
		print("fin : ", main.hud.end_label.text.replace("\n", " / "))
		print("details : ", main.hud.details_label.text.replace("\n", " / "))
		quit()
	return false
