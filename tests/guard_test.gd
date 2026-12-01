extends SceneTree
# Test contrôlé des gardes.

var main: Node
var frame := 0
var g_in: Node
var g_out: Node
var caught := false
const NAMES := ["PATROUILLE", "ENQUETE", "POURSUITE", "ASSOMME", "COURT_A_L_ALARME"]

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _st(g: Node) -> String:
	return NAMES[g.state]

func _hold(g: Node, pos: Vector3, yaw: float) -> void:
	# Le garde reste planté là, à regarder dans la direction donnée.
	var r: Array[Vector3] = [pos]
	g.route = r
	g._route_index = 0
	g.global_position = pos
	g.rotation.y = yaw
	g._start_patrol()

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 2:
		g_in = main.guards[0]
		g_out = main.guards[1]
		g_in.player_caught.connect(func(_p): caught = true)
		main.player.set_physics_process(false)
		main.player.global_position = Vector3(0, 0.1, 30)
	if frame == 10:
		var map: RID = main.get_world_3d().navigation_map
		var p := NavigationServer3D.map_get_path(map, Vector3(11, 0.1, 3), Vector3(0, 0.1, 3), true)
		print("chemin dehors -> salon : ", p.size(), " points, fin ", p[p.size() - 1].snapped(Vector3.ONE * 0.1) if p.size() > 0 else Vector3.INF)
		_hold(g_in, Vector3(-2, 0.1, 4.5), 0.0) # regarde vers le nord
		_hold(g_out, Vector3(-11, 0.1, -9), PI / 2.0) # regarde vers l'ouest, loin de tout
	if frame == 20:
		main.player.crouching = true
		main.player.global_position = Vector3(-6.0, 0.1, -3.0) # dans le bureau, derrière le mur
	if frame == 60:
		print("[derriere le mur du bureau, 40 images] vue=", g_in._can_see(main.player), " soupcon=", g_in.suspicion, " etat=", _st(g_in))
		main.player.global_position = Vector3(-2, 0.1, 5.5) # dans son dos
	if frame == 100:
		print("[dans son dos, 40 images] vue=", g_in._can_see(main.player), " soupcon=", g_in.suspicion, " etat=", _st(g_in))
		main.player.global_position = Vector3(-2, 0.1, 1.0) # en face, accroupi
	if frame == 102:
		print("[en face] vue=", g_in._can_see(main.player))
	if frame > 100 and frame < 200 and frame % 10 == 0:
		print("  soupcon=", snappedf(g_in.suspicion, 0.01), " etat=", _st(g_in))
	if frame == 300:
		print("attrape=", caught, " fini=", main.finished, " ecran=", main.hud.end_label.text.split("\n")[0])
		# Assommage : on relance le garde extérieur et on lui jette la console dans le dos.
		g_out.set_physics_process(true)
		g_out.take_hit(5.0)
		print("coup faible -> ", _st(g_out))
		var item: RigidBody3D
		for c in main.level.get_children():
			if c.has_method("describe") and c.item_name == "Console de jeu":
				item = c
		item.global_position = g_out.global_position + Vector3(-2.0, 1.2, 0)
		item.linear_velocity = Vector3(8.0, 0, 0)
		item.sleeping = false
	if frame == 340:
		print("console lancee -> ", _st(g_out), " | console : ", main.level.get_children().filter(func(c): return c.has_method("describe") and c.item_name == "Console de jeu")[0].describe())
		quit()
	return false
