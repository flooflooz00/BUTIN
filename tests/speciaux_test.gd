extends SceneTree
# Test des objets spéciaux : le perroquet crie quand on le transporte (et les gardes
# l'entendent), la bouteille de nitro explose quand elle tombe (garde assommé, alarme).

var main: Node
var t := 0
var part := 1
var noises := 0

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	root.get_node("Net").contract_id = "villa"
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	root.get_node("NoiseBus").noise_made.connect(func(_pos: Vector3, loudness: float) -> void:
		if loudness >= 0.6:
			noises += 1)

func _find(name: String) -> RigidBody3D:
	for item in main.level.loot_items():
		if item.item_name == name:
			return item
	return null

func _physics_process(_delta: float) -> bool:
	if current_scene != main:
		main = current_scene
		part += 1
		t = 0
	t += 1
	if t == 3:
		for g in main.guards:
			g.set_physics_process(false)
			g.global_position = Vector3(40.0, 0.1, 40.0 + main.guards.find(g) * 3.0)
		if main.dog:
			main.dog.set_physics_process(false)
	if part == 1:
		var parrot := _find("Perroquet du notaire")
		if t == 5:
			print("perroquet : %s ; %s" % [parrot != null, parrot.describe().replace("\n", " / ")])
			noises = 0
		if t > 5 and t < 485:
			# On le promène (comme s'il était porté).
			parrot.linear_velocity = Vector3(sin(t * 0.05) * 1.5, 0.4, cos(t * 0.05) * 1.5)
		if t == 485:
			print("perroquet promene 8 s : cris entendus par les gardes = %d ; bulle = '%s'" % [noises, parrot._bubble.text])
			root.get_node("Net").contract_id = "entrepot"
			root.get_node("Profil").add_money(5000)
			root.get_node("Net").start_heist()
	elif part == 2:
		var nitro := _find("Bouteille de nitro")
		var guard: Node3D = main.guards[0]
		if t == 5:
			print("nitro : %s ; petite (sac) = %s" % [nitro.describe().replace("\n", " / "), nitro.is_small()])
		if t == 90: # (après la seconde de grâce du début de partie)
			guard.global_position = Vector3(-9.8, 0.1, -4.5)
			nitro.global_position = Vector3(-9.8, 3.5, -5.5) # Lâchée de haut, à côté du garde.
			nitro.linear_velocity = Vector3.ZERO
		if t == 200:
			print("nitro tombee : explosee=%s ; garde assomme=%s ; alarme=%s raison=%s" % [nitro.is_broken,
				guard.state == guard.State.KNOCKED_OUT, main.level.alarm.ringing, main.level.alarm.reason])
			quit()
	return false
