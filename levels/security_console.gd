extends Node3D
## La console de la salle de sécurité : en restant devant (touche E maintenue),
## on coupe toutes les caméras et tous les lasers de la carte.

const Tuning := preload("res://core/tuning.gd")
const Props := preload("res://levels/props.gd")

var done := false
var progress := 0.0


func _ready() -> void:
	add_to_group(&"forcable")
	Props.place(self, "butin_props/securityConsole", Vector3.ZERO, 0.0, 1.0)


func _near(p: Node3D) -> bool:
	var flat := global_position - p.global_position
	flat.y = 0.0
	return flat.length() <= 1.8


## Hôte : un joueur qui maintient E devant la console coupe la sécurité peu à peu.
func host_tick(delta: float, players: Array) -> void:
	if done:
		return
	var working := false
	for p in players:
		if p.get("interacting") and _near(p):
			working = true
	if not working:
		return
	progress = minf(1.0, progress + delta / Tuning.CONSOLE_TIME)
	if progress >= 1.0:
		if Net.is_online():
			_cut.rpc()
		else:
			_cut()


@rpc("authority", "call_local", "reliable")
func _cut() -> void:
	done = true
	progress = 1.0
	for node in get_tree().get_nodes_in_group(&"securite"):
		node.call("set_active", false)
	Sfx.play_3d("ui/switch", global_position + Vector3.UP, 0.0)
	var scene := get_tree().current_scene
	var hud: Node = scene.get("hud") if scene else null
	if hud:
		hud.call("flash", "Caméras et lasers coupés !", Color(0.5, 1.0, 0.5))


func hint_for(p: Node3D) -> String:
	if done or not _near(p):
		return ""
	if progress > 0.0:
		return "Tu coupes les caméras et les lasers : %d %%" % int(progress * 100.0)
	return "Maintiens E pour couper les caméras et les lasers"


func net_state() -> float:
	return progress


func net_apply(value: float) -> void:
	progress = value
