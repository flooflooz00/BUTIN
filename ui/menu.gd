extends CanvasLayer
## Menu du jeu : écran titre au lancement, et menu pause avec Échap.
## Il continue de fonctionner quand le jeu est en pause (process_mode = ALWAYS).

signal play_pressed
signal restart_pressed

var _subtitle: Label
var _play_button: Button
var _restart_button: Button
var _help: Label
var _panel: Control


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Fond sombre qui laisse deviner la villa derrière.
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color(0.02, 0.03, 0.08, 0.72)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(520, 0)
	box.position = Vector2(-260, -290)
	box.add_theme_constant_override("separation", 14)
	_panel.add_child(box)

	var title := _label("BUTIN", 110, Color(1.0, 0.8, 0.25))
	box.add_child(title)
	_subtitle = _label("", 26, Color(0.85, 0.85, 0.95))
	box.add_child(_subtitle)
	box.add_child(_spacer(16))

	_play_button = _button("Jouer", _on_play)
	box.add_child(_play_button)
	_restart_button = _button("Recommencer", func() -> void: restart_pressed.emit())
	box.add_child(_restart_button)
	box.add_child(_button("Quitter le jeu", func() -> void: get_tree().quit()))
	box.add_child(_spacer(16))

	# Réglages, sauvegardés dès qu'on les change.
	box.add_child(_slider("Volume", Settings.volume, 0.0, 1.0, _on_volume_changed))
	box.add_child(_slider("Sensibilité de la souris", Settings.mouse_sensitivity, 0.3, 2.5, _on_sensitivity_changed))
	box.add_child(_spacer(10))

	_help = _label("", 17, Color(0.75, 0.78, 0.9))
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_help)


## Écran titre, au lancement du jeu.
func show_title() -> void:
	_subtitle.text = "Le casse de la villa du notaire"
	_play_button.text = "Jouer"
	_restart_button.visible = false
	_help.text = "Pille la villa et charge le butin dans la camionnette avant l'arrivée de la police. Les commandes sont rappelées en bas de l'écran pendant la partie."
	_open()


## Menu pause, avec Échap pendant la partie.
func show_pause(game_over: bool) -> void:
	_subtitle.text = "Pause" if not game_over else "Partie terminée"
	_play_button.text = "Reprendre"
	_play_button.visible = not game_over
	_restart_button.visible = true
	_help.text = "Les gardes ne bougent plus tant que le menu est ouvert."
	_open()


func is_open() -> bool:
	return visible


func close() -> void:
	visible = false
	get_tree().paused = false


func _open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _play_button.visible:
		_play_button.grab_focus()


func _on_play() -> void:
	close()
	play_pressed.emit()


func _on_volume_changed(value: float) -> void:
	Settings.volume = value
	Settings.apply()
	Settings.save()


func _on_sensitivity_changed(value: float) -> void:
	Settings.mouse_sensitivity = value
	Settings.save()


func _unhandled_input(event: InputEvent) -> void:
	# Échap referme le menu pause (pas l'écran titre).
	if visible and event.is_action_pressed("ui_cancel") and _restart_button.visible and _play_button.visible:
		get_viewport().set_input_as_handled()
		_on_play()


# --- Petits outils d'interface ----------------------------------------------------

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	return label


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 52)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(action)
	return button


func _slider(text: String, start: float, min_value: float, max_value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	var label := _label(text, 18, Color(0.85, 0.85, 0.95))
	label.custom_minimum_size = Vector2(240, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = 0.05
	slider.value = start
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	return row


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer
