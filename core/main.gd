extends Node3D
## Point d'entrée du prototype : construit la villa, place le joueur et gère la partie.

const Tuning := preload("res://core/tuning.gd")
const LevelScript := preload("res://levels/villa_greybox.gd")
const PlayerScript := preload("res://player/player.gd")
const HudScript := preload("res://ui/hud.gd")
const GuardScript := preload("res://ai/guard.gd")

var level: LevelScript
var player: PlayerScript
var hud: HudScript
var guards: Array[GuardScript] = []
var time_left := Tuning.RAID_TIME
var finished := false
var _last_tick := -1


func _ready() -> void:
	level = LevelScript.new()
	add_child(level)

	player = PlayerScript.new()
	player.position = level.player_spawn
	player.rotation.y = level.player_spawn_yaw
	add_child(player)

	for points in level.guard_routes:
		var route: Array[Vector3] = []
		route.assign(points)
		var guard: GuardScript = GuardScript.new()
		guard.setup(route, player)
		guard.position = route[0]
		add_child(guard)
		guard.player_caught.connect(_on_player_caught)
		guards.append(guard)

	hud = HudScript.new()
	add_child(hud)


func _process(delta: float) -> void:
	if finished:
		return
	time_left -= delta
	# Tic-tac pendant les 10 dernières secondes.
	var seconds := int(ceil(time_left))
	if seconds <= 10 and seconds != _last_tick and seconds > 0:
		_last_tick = seconds
		Sfx.play_ui("ui/tick", -4.0)
	var secured := level.extraction_zone.secured_value()
	hud.set_timer(time_left)
	hud.set_secured(secured, level.extraction_zone.has_player(player))
	hud.set_aimed(player.get_aimed())
	hud.set_alert(guards.any(func(g: GuardScript) -> bool: return g.is_chasing()))
	if time_left <= 0.0:
		_finish(false, secured, "police")


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		if event.is_action_pressed("restart"):
			get_tree().reload_current_scene()
		return
	if event.is_action_pressed("extract") and level.extraction_zone.has_player(player):
		_finish(true, level.extraction_zone.secured_value())


func _on_player_caught() -> void:
	if not finished:
		_finish(false, 0, "guard")


## reason : "police" (temps écoulé) ou "guard" (attrapé par un garde), seulement en cas d'échec.
func _finish(success: bool, secured: int, reason := "") -> void:
	finished = true
	player.release()
	player.set_physics_process(false)
	for guard in guards:
		guard.set_physics_process(false)
	hud.set_alert(false)
	hud.show_end(success, secured, reason)
	if success:
		Sfx.play_ui("ui/confirmation", 0.0)
	else:
		Sfx.play_ui("ui/glitch", 0.0)
