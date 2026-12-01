extends CanvasLayer
## Menu du jeu :
## - écran titre au lancement (jouer seul, héberger ou rejoindre une partie) ;
## - salon d'attente avant une partie à plusieurs ;
## - menu pause avec Échap (en multijoueur, le jeu continue derrière).
## Il continue de fonctionner quand le jeu est en pause (process_mode = ALWAYS).

signal play_pressed
signal restart_pressed
## Quitter la partie à plusieurs et revenir à l'écran titre.
signal leave_pressed

var _subtitle: Label
var _status: Label
var _help: Label
var _panel: Control
# Écran titre.
var _title_box: VBoxContainer
var _name_field: LineEdit
var _address_field: LineEdit
# Salon d'attente.
var _lobby_box: VBoxContainer
var _lobby_list: Label
var _start_button: Button
# Menu pause.
var _pause_box: VBoxContainer
# La planque : le magot et l'équipement.
var _planque_box: VBoxContainer
var _money_label: Label
var _shop_rows: VBoxContainer
## Le bouton « Quitter le jeu » et les réglages (cachés à la planque, pour la place).
var _common_nodes: Array[Control] = []
var _resume_button: Button
var _restart_button: Button
var _leave_button: Button


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Fond sombre qui laisse deviner la villa derrière.
	_panel = ColorRect.new()
	(_panel as ColorRect).color = Color(0.02, 0.03, 0.08, 0.72)
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_panel)

	# Le menu est toujours centré dans la fenêtre, quelle que soit sa taille.
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)

	box.add_child(_label("BUTIN", 72, Color(1.0, 0.8, 0.25)))
	_subtitle = _label("", 22, Color(0.85, 0.85, 0.95))
	box.add_child(_subtitle)

	# --- Écran titre ---
	_title_box = _section(box)
	_name_field = _field("Pseudo", Settings.player_name, 16)
	_title_box.add_child(_row("Pseudo", _name_field))
	_title_box.add_child(_button("Jouer seul", _on_play))
	_title_box.add_child(_button("La planque (équipement)", _show_planque))
	_title_box.add_child(_button("Héberger une partie", _on_host))
	_address_field = _field("Adresse IP de l'hôte", Settings.join_address, 64)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	join_row.add_child(_address_field)
	var join_button := _button("Rejoindre", _on_join)
	join_button.custom_minimum_size.x = 180
	join_row.add_child(join_button)
	_title_box.add_child(join_row)

	# --- Salon d'attente ---
	_lobby_box = _section(box)
	_lobby_list = _label("", 22, Color(1.0, 1.0, 1.0))
	_lobby_box.add_child(_lobby_list)
	_start_button = _button("Lancer la partie", func() -> void: Net.start_game())
	_lobby_box.add_child(_start_button)
	_lobby_box.add_child(_button("Quitter le salon", _on_leave_lobby))

	# --- La planque ---
	_planque_box = _section(box)
	_money_label = _label("", 24, Color(1.0, 0.85, 0.3))
	_planque_box.add_child(_money_label)
	_shop_rows = VBoxContainer.new()
	_shop_rows.add_theme_constant_override("separation", 6)
	_planque_box.add_child(_shop_rows)
	_planque_box.add_child(_button("Retour", show_title))

	# --- Menu pause ---
	_pause_box = _section(box)
	_resume_button = _button("Reprendre", _on_play)
	_pause_box.add_child(_resume_button)
	_restart_button = _button("Recommencer", func() -> void: restart_pressed.emit())
	_pause_box.add_child(_restart_button)
	_leave_button = _button("Quitter la partie", func() -> void: leave_pressed.emit())
	_pause_box.add_child(_leave_button)

	var quit_button := _button("Quitter le jeu", func() -> void: get_tree().quit())
	box.add_child(quit_button)
	_common_nodes.append(quit_button)

	# Réglages, sauvegardés dès qu'on les change.
	for row in [_slider("Volume", Settings.volume, 0.0, 1.0, _on_volume_changed),
			_slider("Musique", Settings.music_volume, 0.0, 1.0, _on_music_changed),
			_slider("Sensibilité de la souris", Settings.mouse_sensitivity, 0.3, 2.5, _on_sensitivity_changed)]:
		box.add_child(row)
		_common_nodes.append(row)
	var outlines := CheckBox.new()
	outlines.text = "Contours style BUTIN"
	outlines.button_pressed = Settings.outlines
	outlines.add_theme_font_size_override("font_size", 18)
	outlines.toggled.connect(func(on: bool) -> void:
		Settings.outlines = on
		Settings.save())
	box.add_child(outlines)
	_common_nodes.append(outlines)

	_status = _label("", 17, Color(1.0, 0.75, 0.4))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_help = _label("", 15, Color(0.75, 0.78, 0.9))
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_help)

	Net.players_changed.connect(_refresh_lobby)
	Net.status_changed.connect(func(text: String) -> void: _status.text = text)


## Écran titre, au lancement du jeu.
func show_title() -> void:
	_subtitle.text = "Le casse de la villa du notaire"
	_show_section(_title_box)
	_help.text = "Pille la villa et charge le butin dans la camionnette avant l'arrivée de la police.\n" \
		+ "À plusieurs : l'un héberge, les autres rejoignent avec son adresse IP (127.0.0.1 sur le même PC)."
	# Message laissé par la partie précédente (l'hôte est parti…).
	_status.text = str(Engine.get_meta("net_message", ""))
	if Engine.has_meta("net_message"):
		Engine.remove_meta("net_message")
	_open(true)


## Menu pause, avec Échap pendant la partie.
func show_pause(game_over: bool) -> void:
	var online := Net.is_online()
	_subtitle.text = "Partie terminée" if game_over else "Pause"
	_show_section(_pause_box)
	_resume_button.visible = not game_over
	# En multijoueur, seul l'hôte peut recommencer la partie pour tout le monde.
	_restart_button.visible = Net.is_host()
	_leave_button.visible = online
	_status.text = ""
	if online:
		_help.text = "Partie à plusieurs : le jeu continue pendant que ce menu est ouvert !"
	else:
		_help.text = "Les gardes ne bougent plus tant que le menu est ouvert."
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


func _show_section(section: Control) -> void:
	for s in [_title_box, _lobby_box, _pause_box, _planque_box]:
		s.visible = s == section
	for node in _common_nodes:
		node.visible = section != _planque_box


func _on_play() -> void:
	close()
	play_pressed.emit()


func _on_host() -> void:
	_save_fields()
	if Net.host_game():
		_status.text = "Salon ouvert. Les autres joueurs peuvent te rejoindre avec l'adresse IP de cet ordinateur " \
			+ "(127.0.0.1 sur le même ordinateur)."
		_show_lobby()


func _on_join() -> void:
	_save_fields()
	if Net.join_game(_address_field.text):
		_show_lobby()


## La planque : on y dépense son magot en équipement pour les prochains casses.
func _show_planque() -> void:
	_subtitle.text = "La planque"
	_show_section(_planque_box)
	_help.text = "L'équipement sert à chaque partie (en multijoueur, celui de chacun compte)."
	_status.text = ""
	_refresh_planque()


func _refresh_planque() -> void:
	_money_label.text = "Ton magot : %d $" % Profil.money
	for child in _shop_rows.get_children():
		child.queue_free()
	for entry in Profil.CATALOG:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var text := _label("%s\n%s" % [entry["name"], entry["desc"]], 14, Color(0.9, 0.9, 0.95))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var id: String = entry["id"]
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 40)
		button.add_theme_font_size_override("font_size", 17)
		if Profil.has(id):
			button.text = "Acheté ✓"
			button.disabled = true
		else:
			button.text = "%d $" % int(entry["price"])
			button.disabled = Profil.money < int(entry["price"])
			button.pressed.connect(func() -> void:
				if Profil.buy(id):
					Sfx.play_ui("ui/confirmation", -4.0)
					_refresh_planque())
		row.add_child(button)
		_shop_rows.add_child(row)


func _on_leave_lobby() -> void:
	Net.leave()
	_status.text = ""
	show_title()


func _save_fields() -> void:
	Settings.player_name = _name_field.text.strip_edges().left(16)
	if Settings.player_name == "":
		Settings.player_name = "Joueur"
	Settings.join_address = _address_field.text.strip_edges()
	Settings.save()
	Net.my_name = Settings.player_name


func _show_lobby() -> void:
	_subtitle.text = "Salon d'attente"
	_show_section(_lobby_box)
	_help.text = "La partie commence quand l'hôte clique sur « Lancer la partie ».\n" \
		+ "À partir de 4 joueurs, l'un de vous sera secrètement la balance…"
	_refresh_lobby()


func _refresh_lobby() -> void:
	if not _lobby_box.visible:
		return
	var lines := PackedStringArray()
	for id in Net.player_ids():
		if Net.players.has(id):
			lines.append(("★ " if id == 1 else "• ") + Net.player_name(id))
	_lobby_list.text = "Joueurs (%d/%d) :\n%s" % [lines.size(), Net.MAX_PLAYERS, "\n".join(lines)]
	_start_button.visible = Net.is_host() and Net.is_online()


func _on_volume_changed(value: float) -> void:
	Settings.volume = value
	Settings.apply()
	Settings.save()


func _on_music_changed(value: float) -> void:
	Settings.music_volume = value
	Settings.save()
	for music in get_tree().get_nodes_in_group(&"musique"):
		music.call("apply_volume")


func _on_sensitivity_changed(value: float) -> void:
	Settings.mouse_sensitivity = value
	Settings.save()


func _unhandled_input(event: InputEvent) -> void:
	# Échap referme le menu pause (pas l'écran titre ni le salon).
	if visible and event.is_action_pressed("ui_cancel") and _pause_box.visible and _resume_button.visible:
		get_viewport().set_input_as_handled()
		_on_play()


# --- Petits outils d'interface ----------------------------------------------------

func _section(parent: Control) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 8)
	parent.add_child(section)
	return section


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
	button.custom_minimum_size = Vector2(0, 44)
	button.add_theme_font_size_override("font_size", 21)
	button.pressed.connect(action)
	return button


func _field(placeholder: String, text: String, max_length: int) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = placeholder
	field.text = text
	field.max_length = max_length
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_size_override("font_size", 20)
	return field


func _row(text: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	var label := _label(text, 18, Color(0.85, 0.85, 0.95))
	label.custom_minimum_size = Vector2(200, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(label)
	row.add_child(control)
	return row


func _slider(text: String, start: float, min_value: float, max_value: float, on_change: Callable) -> Control:
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = 0.05
	slider.value = start
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(on_change)
	return _row(text, slider)

