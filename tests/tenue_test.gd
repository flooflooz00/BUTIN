extends SceneTree
# Test de la penderie : choisir une tenue, la voir sur le personnage, la retrouver sauvegardée.

var scene: Node
var frame := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	scene = load("res://scenes/planque.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene

func _salopette_color(node: Node) -> Variant:
	var mesh := node as MeshInstance3D
	if mesh and mesh.mesh:
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.mesh.surface_get_material(i)
			if mat and mat.resource_name == "Salopette":
				var shown: Material = mesh.get_surface_override_material(i)
				return (shown if shown else mat).albedo_color
	for child in node.get_children():
		var found = _salopette_color(child)
		if found != null:
			return found
	return null

func _process(_delta: float) -> bool:
	frame += 1
	var profil := root.get_node("Profil")
	if frame == 5:
		print("penderie : indice '%s'" % scene._prompt_text("wardrobe"))
		profil.outfit = [0, 0]
		scene.player.global_position = scene.garage.spots["wardrobe"]
		scene._interact("wardrobe")
	if frame == 10:
		var ui: Node = scene._overlay
		print("fenetre : %s ; nuancier salopette : %d couleurs" % [ui != null, ui._grids[0][0].get_child_count()])
		# Choisir le bleu de travail (numéro 2), toujours débloqué.
		ui._grids[0][0].get_child(2).pressed.emit()
	if frame == 14:
		# Le braqueur tel que les autres le voient, habillé avec cette tenue.
		var rig: Node3D = load("res://player/character_rig.gd").new()
		root.add_child(rig)
		rig.setup(0, profil.outfit)
		print("tenue choisie : %s ; salopette du braqueur : %s (bleu attendu)" % [profil.outfit, _salopette_color(rig)])
		profil.load_profile()
		print("tenue apres rechargement du profil : %s" % [profil.outfit])
		profil.outfit = [0, 0]
		profil.save()
		quit()
	return false
