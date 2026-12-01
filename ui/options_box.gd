extends VBoxContainer
## Les réglages du jeu (son, souris, graphismes), les mêmes dans le menu principal
## et dans le menu pause. Chaque changement est appliqué et sauvegardé tout de suite.


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	add_child(_slider("Volume", Settings.volume, 0.0, 1.0, func(value: float) -> void:
		Settings.volume = value
		Settings.apply()
		Settings.save()))
	add_child(_slider("Musique", Settings.music_volume, 0.0, 1.0, func(value: float) -> void:
		Settings.music_volume = value
		Settings.save()
		for music in get_tree().get_nodes_in_group(&"musique"):
			music.call("apply_volume")))
	add_child(_slider("Souris", Settings.mouse_sensitivity, 0.3, 2.5, func(value: float) -> void:
		Settings.mouse_sensitivity = value
		Settings.save()))
	add_child(_check("Contours style BUTIN", Settings.outlines, func(on: bool) -> void:
		Settings.outlines = on
		Settings.save()))
	add_child(_check("Plein écran", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply()
		Settings.save()))


func _slider(text: String, start: float, min_value: float, max_value: float, on_change: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(130, 0)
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


func _check(text: String, start: bool, on_toggle: Callable) -> CheckBox:
	var check := CheckBox.new()
	check.text = text
	check.button_pressed = start
	check.toggled.connect(on_toggle)
	return check
