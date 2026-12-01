extends CanvasLayer
## Le menu pause (touche Échap), à la planque et pendant un casse.
## En multijoueur, le jeu continue derrière. L'écran d'accueil est ailleurs (ui/accueil.gd).
## Il continue de fonctionner quand le jeu est en pause (process_mode = ALWAYS).

const StyleUi := preload("res://ui/style_ui.gd")
const OptionsBox := preload("res://ui/options_box.gd")
const ACCUEIL_SCENE := "res://scenes/accueil.tscn"

signal play_pressed
## Abandonner le casse et retourner à la planque (l'hôte, ou le joueur seul).
signal restart_pressed
## Quitter la partie à plusieurs et revenir à sa propre planque.
signal leave_pressed

var _subtitle: Label
var _status: Label
var _help: Label
var _panel: Control
var _resume_button: Button
var _restart_button: Button
var _leave_button: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	# Fond sombre qui laisse deviner le décor derrière, et bandes « chantier » en haut et en bas.
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color(0.02, 0.02, 0.04, 0.7)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.theme = StyleUi.theme()
	add_child(_panel)
	for top in [true, false]:
		var bar := StyleUi.stripes_bar(22)
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if not top:
			bar.offset_top = -22
		_panel.add_child(bar)

	# Le menu est toujours centré dans la fenêtre, quelle que soit sa taille.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(580, 0)
	center.add_child(frame)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)

	var title := StyleUi.title_label(64)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_subtitle = _label("", 24, StyleUi.BLANC)
	box.add_child(_subtitle)

	_resume_button = _button("Reprendre", _on_play)
	box.add_child(_resume_button)
	_restart_button = _button("Abandonner : retour à la planque", func() -> void: restart_pressed.emit())
	box.add_child(_restart_button)
	_leave_button = _button("Quitter la bande (retour à ta planque)", func() -> void: leave_pressed.emit())
	box.add_child(_leave_button)
	box.add_child(_button("Menu principal", _to_main_menu))
	box.add_child(_button("Quitter le jeu", func() -> void: get_tree().quit()))

	var separator := HSeparator.new()
	separator.add_theme_constant_override("separation", 14)
	box.add_child(separator)
	box.add_child(OptionsBox.new())

	_status = _label("", 17, Color(1.0, 0.75, 0.4))
	box.add_child(_status)
	_help = _label("", 15, Color(0.78, 0.8, 0.9))
	box.add_child(_help)

	Net.status_changed.connect(func(text: String) -> void: _status.text = text)


## Menu pause, avec Échap. in_planque : à la planque, il n'y a pas de casse à abandonner.
func show_pause(game_over: bool, in_planque := false) -> void:
	var online := Net.is_online()
	_subtitle.text = "Partie terminée" if game_over else "Pause"
	_resume_button.visible = not game_over
	# Seul l'hôte (ou le joueur seul) ramène la bande à la planque.
	_restart_button.visible = Net.is_host() and not in_planque
	_leave_button.visible = online
	_status.text = ""
	if online:
		_help.text = "Partie à plusieurs : le jeu continue pendant que ce menu est ouvert !"
	else:
		_help.text = "Le jeu est en pause tant que ce menu est ouvert."
	_open(not online)


func is_open() -> bool:
	return visible


func close() -> void:
	visible = false
	get_tree().paused = false


func _open(pause_game: bool) -> void:
	visible = true
	get_tree().paused = pause_game
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_play() -> void:
	close()
	play_pressed.emit()


## Retour à l'écran d'accueil : on quitte la partie à plusieurs, s'il y en a une.
func _to_main_menu() -> void:
	Net.leave()
	close()
	get_tree().change_scene_to_file(ACCUEIL_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	# Échap referme le menu pause.
	if visible and event.is_action_pressed("ui_cancel") and _resume_button.visible:
		get_viewport().set_input_as_handled()
		_on_play()


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 46)
	button.add_theme_font_size_override("font_size", 21)
	button.pressed.connect(action)
	StyleUi.juice(button)
	return button
