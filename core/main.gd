extends Node3D
## Point d'entrée du jeu : construit la villa, place le joueur et les gardes, et gère la partie
## (chrono, menus, fin de partie).

const Tuning := preload("res://core/tuning.gd")
const LevelScript := preload("res://levels/villa_greybox.gd")
const PlayerScript := preload("res://player/player.gd")
const HudScript := preload("res://ui/hud.gd")
const MenuScript := preload("res://ui/menu.gd")
const GuardScript := preload("res://ai/guard.gd")

var level: LevelScript
var player: PlayerScript
var hud: HudScript
var menu: MenuScript
var guards: Array[GuardScript] = []
var time_left := Tuning.RAID_TIME
var finished := false
var _last_tick := -1
## L'objet de butin que le joueur regarde (sa valeur s'affiche au-dessus).
var _highlighted: Node = null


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

	menu = MenuScript.new()
	add_child(menu)
	menu.play_pressed.connect(_on_play)
	menu.restart_pressed.connect(_restart)

	# L'écran titre ne s'affiche qu'au lancement du jeu, pas quand on recommence une partie.
	if Engine.has_meta("skip_title"):
		menu.close()
		_on_play()
	else:
		hud.visible = false # Pas d'interface de jeu derrière l'écran titre.
		menu.show_title()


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
	var aimed := player.get_aimed()
	hud.set_aimed(aimed)
	_highlight(aimed)
	hud.set_alert(guards.any(func(g: GuardScript) -> bool: return g.is_chasing()))
	if time_left <= 0.0:
		_finish(false, "police")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		menu.show_pause(finished)
		get_viewport().set_input_as_handled()
		return
	if finished:
		if event.is_action_pressed("restart"):
			_restart()
		return
	if event.is_action_pressed("extract") and level.extraction_zone.has_player(player):
		_finish(true)


func _on_play() -> void:
	hud.visible = true
	if not finished:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart() -> void:
	Engine.set_meta("skip_title", true)
	get_tree().paused = false
	get_tree().reload_current_scene()


## Affiche la valeur au-dessus de l'objet regardé, et la cache sur l'objet d'avant.
func _highlight(target: Object) -> void:
	var item: Node = target as Node if target != null and target.has_method("set_highlighted") else null
	if item == _highlighted:
		return
	if _highlighted != null and is_instance_valid(_highlighted):
		_highlighted.call("set_highlighted", false)
	_highlighted = item
	if item != null:
		item.call("set_highlighted", true)


func _on_player_caught() -> void:
	if not finished:
		_finish(false, "guard")


## reason : "police" (temps écoulé) ou "guard" (attrapé par un garde), seulement en cas d'échec.
func _finish(success: bool, reason := "") -> void:
	finished = true
	_highlight(null)
	player.release()
	player.set_physics_process(false)
	for guard in guards:
		guard.set_physics_process(false)
	hud.set_alert(false)

	# Ce qui a été emporté, et ce qui a été perdu en cassant des objets.
	var secured := 0
	var lines := PackedStringArray()
	if success:
		for item in level.extraction_zone.secured_items():
			secured += int(item.call("current_value"))
			lines.append("%s : %d $" % [item.get("item_name"), item.call("current_value")])
	var lost := 0
	for item in level.loot_items():
		lost += int(item.get("base_value")) - int(item.call("current_value"))
	if lost > 0:
		lines.append("Perdu en cassant ou abîmant des objets : -%d $" % lost)
	hud.show_end(success, secured, reason, "\n".join(lines))

	if success:
		Sfx.play_ui("ui/confirmation", 0.0)
	else:
		Sfx.play_ui("ui/glitch", 0.0)
