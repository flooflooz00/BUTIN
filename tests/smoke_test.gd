extends SceneTree
# Test de fumée : charge la partie, attrape un objet, le dépose dans la zone d'extraction.

var main: Node
var frame := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _find_loot(n: String) -> RigidBody3D:
	for c in main.level.get_children():
		if c.has_method("describe") and c.item_name == n:
			return c
	return null

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 120:
		var broken := []
		for c in main.level.get_children():
			if c.has_method("describe"):
				print("  ", c.describe().replace("\n", " | "), " @ ", c.global_position.snapped(Vector3.ONE * 0.01))
				if c.value < c.base_value:
					broken.append(c.item_name)
		print("OBJETS ABIMES AU DEMARRAGE : ", broken)
		print("alarme : sonne=", main.level.alarm.ringing, " aube dans ", int(main.level.alarm.quiet_left), " s")
		# Place le joueur devant la console et vise-la.
		var console := _find_loot("Console de jeu")
		main.player.global_position = Vector3(console.global_position.x, 0.1, console.global_position.z + 1.6)
		main.player.rotation.y = 0.0
		main.player.camera.rotation.x = -0.59
	if frame == 125:
		main.player._try_grab()
		print("objet porte : ", main.player.held.item_name if main.player.held else "rien")
	if frame > 130 and frame < 330:
		# Marche vers la porte puis jusqu'à la zone, en regardant où il va.
		var pl: Vector3 = main.player.global_position
		var goal := Vector3(5.4, pl.y, 4.6)
		if frame >= 150:
			goal = Vector3(0, pl.y, 4.6)
		if frame >= 230:
			goal = Vector3(0, pl.y, 11.0)
		var step := (goal - pl).limit_length(0.07)
		if step.length() > 0.01:
			main.player.rotation.y = atan2(-step.x, -step.z)
		main.player.camera.rotation.x = -0.3
		main.player.global_position = pl + step
	if frame == 330:
		print("distance objet-joueur : ", main.player.held.global_position.distance_to(main.player.global_position) if main.player.held else -1.0)
		main.player.release_requested.emit()
	if frame == 420:
		print("joueur dans la zone : ", main.level.extraction_zone.has_player(main.player))
		print("valeur securisee : ", main.level.extraction_zone.secured_value())
		var vase := _find_loot("Vase Ming")
		main.player.global_position = Vector3(vase.global_position.x, 0.1, vase.global_position.z + 1.6)
		main.player.rotation.y = 0.0
		main.player.camera.rotation.x = -0.38
	if frame == 425:
		main.player._try_grab()
		print("objet porte : ", main.player.held.item_name if main.player.held else "rien")
	if frame == 435:
		main.player.throw_requested.emit()
	if frame == 560:
		print("vase apres lancer : ", _find_loot("Vase Ming").describe().replace("\n", " | "))
		quit()
	return false
