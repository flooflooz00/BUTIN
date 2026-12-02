extends SceneTree
# Test réseau du port, côté HÔTE (à lancer en même temps que net_port_client.gd) :
# l'invité monte dans le chariot élévateur et le conduit ; l'hôte doit le voir au volant,
# et le chariot doit avancer (l'hôte simule, l'invité commande).

var main: Node
var net: Node
var frame := 0
var g := -1
var start := Vector3.ZERO

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Profil").add_money(5000) # L'entrée du port.
	net = root.get_node("Net")
	main = load("res://scenes/planque.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 10:
		net.my_name = "Hote"
		net.contract_id = "entrepot"
		print("[HOTE] heberge : ", net.host_game())
	if g < 0 and net.players.size() >= 2 and current_scene == main and main.name == "Planque":
		g = 0
		net.set_contract("entrepot")
		print("[HOTE] depart pour le port : ", net.start_heist())
	if current_scene != main:
		main = current_scene
		g = 0
	if main.name != "Main":
		return frame > 4000
	g += 1
	if g == 30:
		for gd in main.guards:
			gd.set_physics_process(false)
			gd.global_position = Vector3(40.0, 0.1, 40.0 + main.guards.find(gd) * 3.0)
		if main.dog:
			main.dog.set_physics_process(false)
			main.dog.global_position = Vector3(-40.0, 0.1, 40.0)
		main.player.set_physics_process(false)
		main.player.global_position = Vector3(10.0, 0.1, 10.0)
		start = main.level.forklift.global_position
	if g == 200: # (pendant que l'invité conduit)
		var lift = main.level.forklift
		print("[HOTE] conducteur du chariot : %d (invite = %s) ; chariot deplace de %.1f m" % [lift.seat.driver_id,
			lift.seat.driver_id != 1 and lift.seat.driver_id != 0, lift.global_position.distance_to(start)])
	if g == 600:
		print("[HOTE] fin")
		quit()
	return false
