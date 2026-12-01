extends SceneTree
# Test de l'écran d'accueil : les panneaux, « Jouer seul » vers la planque,
# et le retour au menu principal depuis le menu pause.

var frame := 0
var step := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	var scene: Node = load("res://scenes/accueil.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene

func _process(_delta: float) -> bool:
	frame += 1
	var scene := current_scene
	if frame == 10:
		var labels: Array = []
		for b in scene._main_buttons.get_children():
			labels.append(b.text)
		print("accueil : boutons = %s" % ", ".join(labels))
		print("theme pose : %s ; style des boutons : %s" % [scene._ui.get_child(0).theme != null,
			scene._main_buttons.get_child(0).get_theme_stylebox("normal").get_class()])
		scene._show_multiplayer()
	if frame == 12:
		print("panneau multijoueur : visible=%s pseudo='%s' adresse='%s'" % [scene._side.visible, scene._name_field.text, scene._address_field.text])
		scene._show_options()
	if frame == 14:
		print("panneau options : %d reglages" % scene._side_box.get_child(2).get_child_count())
		scene._on_solo()
	if frame == 40 and step == 0:
		step = 1
		print("apres Jouer seul : scene=%s en ligne=%s" % [scene.name, root.get_node("Net").is_online()])
		scene.menu.show_pause(false, true)
		scene.menu._to_main_menu()
	if frame == 70 and step == 1:
		print("apres Menu principal : scene=%s pause=%s" % [scene.name, paused])
		quit()
	return false
