extends SceneTree
# Test réseau du port, côté INVITÉ (à lancer en même temps que net_port_host.gd).

var main: Node
var net: Node
var frame := 0
var g := -1
var start := Vector3.ZERO

func _initialize() -> void:
	root.get_node("Profil").use_path("user://profil_test_invite.cfg")
	net = root.get_node("Net")
	main = load("res://scenes/planque.tscn").instantiate()
	root.add_child(main)
	current_scene = main

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 10:
		net.my_name = "Invite"
		print("[INVITE] rejoint : ", net.join_game("127.0.0.1"))
	if current_scene != main:
		main = current_scene
		g = 0
		print("[INVITE] scene chargee : %s" % main.name)
	if main == null or main.name != "Main":
		return frame > 4000
	g += 1
	var p = main.player
	var lift = main.level.forklift
	if g == 40:
		print("[INVITE] au port : chariot=%s grue=%s conteneur=%s" % [lift != null, main.level.crane != null, main.level.watch_container != null])
		p.global_position = lift.seat_position() + Vector3(1.0, 0.0, 0.0)
	if g == 60:
		Input.action_press("interact")
	if g == 64:
		Input.action_release("interact")
	if g == 100:
		print("[INVITE] au volant : %s" % (p.vehicle == lift))
		start = lift.global_position
		Input.action_press("move_forward")
	if g == 220:
		Input.action_release("move_forward")
	if g == 260:
		print("[INVITE] le chariot (vu de chez moi) a avance de %.1f m ; je suis assis dessus : %s" % [lift.global_position.distance_to(start),
			p.global_position.distance_to(lift.seat_position()) < 0.5])
	if g == 300:
		print("[INVITE] roulis du yacht : sans objet ici ; horloge commune = %.1f s" % main.elapsed)
		quit()
	return false
