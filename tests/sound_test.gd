extends SceneTree
# Vérifie que chaque son utilisé existe, et que les événements du jeu déclenchent bien des sons.

const FAMILIES := [
	"impact/footstep_wood", "impact/footstep_grass", "impact/footstep_concrete",
	"impact/impactGlass_light", "impact/impactGlass_medium", "impact/impactGlass_heavy",
	"impact/impactMetal_light", "impact/impactMetal_medium", "impact/impactMetal_heavy",
	"impact/impactWood_light", "impact/impactWood_medium", "impact/impactWood_heavy",
	"impact/impactPlate_light", "impact/impactPlate_medium", "impact/impactPlate_heavy",
	"impact/impactSoft_medium", "impact/impactSoft_heavy", "impact/impactPunch_heavy", "impact/impactPlank_medium",
	"ui/question", "ui/error", "ui/tick", "ui/confirmation", "ui/glitch",
]

var main: Node
var sfx: Node
var frame := 0
var played := {}

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test.cfg") # Jamais le vrai magot du joueur.
	sfx = root.get_node("Sfx")
	for f in FAMILIES:
		var n: int = sfx._variants(f).size()
		if n == 0:
			print("MANQUE : ", f)
	print("familles verifiees : ", FAMILIES.size())
	Engine.set_meta("skip_title", true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	sfx.child_entered_tree.connect(_on_sound)

func _on_sound(node: Node) -> void:
	var stream: AudioStream = node.get("stream")
	if stream:
		var key := stream.resource_path.get_file().get_basename().rstrip("0123456789").trim_suffix("_")
		played[key] = played.get(key, 0) + 1

func _physics_process(_delta: float) -> bool:
	frame += 1
	var p: Node3D = main.player
	if frame == 5:
		main.guards[1].set_physics_process(false)
		Input.action_press("move_forward") # le joueur marche vers la maison (allée puis parquet)
	if frame == 60:
		Input.action_press("sprint")
	if frame == 120:
		Input.action_release("sprint")
		Input.action_release("move_forward")
		print("joueur a : ", p.global_position.snapped(Vector3.ONE * 0.1))
		# Pas sur l'herbe.
		p.global_position = Vector3(-12, 0.1, 10)
		Input.action_press("move_forward")
	if frame == 160:
		Input.action_release("move_forward")
		main.level.alarm.trigger("garde")
		main.level.alarm.police_left = 3.0 # tic-tac des dernières secondes
		# Le vase tombe de haut : choc + casse.
		for c in main.level.get_children():
			if c.has_method("describe") and c.item_name == "Vase Ming":
				c.global_position = Vector3(2.0, 1.5, -0.5)
				c.sleeping = false
				c.linear_velocity = Vector3(0, -9.0, 0)
	if frame == 200:
		# Un garde voit le joueur : « ? » puis alerte.
		var g: Node3D = main.guards[0]
		var r: Array[Vector3] = [Vector3(-2, 0.1, 4.5)]
		g.route = r
		g._route_index = 0
		g.global_position = r[0]
		g.rotation.y = 0.0
		g._start_patrol()
		p.global_position = Vector3(-2, 0.1, 1.0)
	if frame == 330:
		main.guards[0].take_hit(100.0) # assommé
	if frame == 560:
		var keys := played.keys()
		keys.sort()
		for k in keys:
			print("  ", k, " x", played[k])
		quit()
	return false
