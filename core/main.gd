extends Node3D
## Point d'entrée du prototype : construit la villa, place le joueur et gère la partie.

const Tuning := preload("res://core/tuning.gd")
const LevelScript := preload("res://levels/villa_greybox.gd")
const PlayerScript := preload("res://player/player.gd")
const HudScript := preload("res://ui/hud.gd")

var level: LevelScript
var player: PlayerScript
var hud: HudScript
var time_left := Tuning.RAID_TIME
var finished := false


func _ready() -> void:
	level = LevelScript.new()
	add_child(level)

	player = PlayerScript.new()
	player.position = level.player_spawn
	player.rotation.y = level.player_spawn_yaw
	add_child(player)

	hud = HudScript.new()
	add_child(hud)


func _process(delta: float) -> void:
	if finished:
		return
	time_left -= delta
	var secured := level.extraction_zone.secured_value()
	hud.set_timer(time_left)
	hud.set_secured(secured, level.extraction_zone.has_player(player))
	hud.set_aimed(player.get_aimed())
	if time_left <= 0.0:
		_finish(false, secured)


func _unhandled_input(event: InputEvent) -> void:
	if finished:
		if event.is_action_pressed("restart"):
			get_tree().reload_current_scene()
		return
	if event.is_action_pressed("extract") and level.extraction_zone.has_player(player):
		_finish(true, level.extraction_zone.secured_value())


func _finish(success: bool, secured: int) -> void:
	finished = true
	player.release()
	player.set_physics_process(false)
	hud.show_end(success, secured)
