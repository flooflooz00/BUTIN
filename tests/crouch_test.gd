extends SceneTree
# Test : se cacher baissé derrière le canapé, se relever, et rester baissé sous un obstacle.

var main: Node
var frame := 0
var g: Node
var p: Node

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 5:
		g = main.guards[0]
		p = main.player
		main.guards[1].set_physics_process(false)
		var r: Array[Vector3] = [Vector3(7.0, 0.1, 2.0)]
		g.route = r
		g._route_index = 0
		g.global_position = r[0]
		g.rotation.y = deg_to_rad(90.0) # regarde vers l'ouest, vers le canapé
		g._start_patrol()
		p.global_position = Vector3(2.6, 0.1, 2.0) # derrière le canapé
		Input.action_press("crouch")
	if frame == 80:
		print("[baisse derriere le canape] vue=", g._can_see(p), " soupcon=", snappedf(g.suspicion, 0.01),
			" etat=", g.state, " taille=", p._capsule.height, " yeux=", snappedf(p.camera.position.y, 0.01))
		Input.action_release("crouch")
	if frame == 100:
		print("[releve derriere le canapé] vue=", g._can_see(p), " soupcon=", snappedf(g.suspicion, 0.01),
			" taille=", p._capsule.height, " yeux=", snappedf(p.camera.position.y, 0.01))
		# Obstacle bas au-dessus de la tête, dans le jardin.
		g.set_physics_process(false)
		p.global_position = Vector3(-12.0, 0.1, 15.0)
		Input.action_press("crouch")
	if frame == 110:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.0, 0.2, 2.0)
		col.shape = box
		body.add_child(col)
		body.position = p.global_position + Vector3(0, 1.3, 0)
		main.add_child(body)
	if frame == 120:
		Input.action_release("crouch")
	if frame == 150:
		print("[sous un obstacle, Ctrl lache] baisse=", p.crouching, " taille=", p._capsule.height)
		p.global_position += Vector3(3.0, 0.0, 0.0) # on sort de dessous
	if frame == 180:
		print("[sorti de dessous] baisse=", p.crouching, " taille=", p._capsule.height)
		quit()
	return false
