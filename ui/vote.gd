extends CanvasLayer
## Le vote dans la camionnette : « Qui est la balance ? ».
## Un bouton par joueur (sauf soi-même), plus « Personne ». Le vote est secret.

## Le joueur a voté. target_id : l'accusé, ou 0 pour « Personne ».
signal voted(target_id: int)

const StyleUi := preload("res://ui/style_ui.gd")

var _time_left := 0.0
var _timer_label: Label
var _info: Label
var _buttons: Array[Button] = []


## ids, names : les joueurs ; me : mon identifiant ; can_vote : faux pour un joueur arrêté.
func open(ids: Array, names: Array, me: int, duration: float, can_vote: bool) -> void:
	layer = 20
	_time_left = duration
	var panel := ColorRect.new()
	panel.color = Color(0.02, 0.03, 0.08, 0.85)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.theme = StyleUi.theme()
	add_child(panel)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	var frame := PanelContainer.new()
	center.add_child(frame)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 10)
	frame.add_child(box)
	box.add_child(StyleUi.stripes_bar(14))

	box.add_child(_label("VOTE DANS LA CAMIONNETTE", 40, Color(1.0, 0.8, 0.25)))
	box.add_child(_label("Qui est la balance ?", 26, Color.WHITE))
	_timer_label = _label("", 20, Color(0.8, 0.85, 1.0))
	box.add_child(_timer_label)
	for i in ids.size():
		if ids[i] == me:
			continue
		var button := _button(str(names[i]), ids[i])
		box.add_child(button)
	box.add_child(_button("Personne (on ne sait pas)", 0))
	_info = _label("Le vote est secret. Démasquer la balance lui fait perdre sa part ;\naccuser un innocent lui fait perdre la sienne.", 16, Color(0.75, 0.78, 0.9))
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_info)
	if not can_vote:
		_lock("Tu as été arrêté : tu ne votes pas.")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	_time_left = maxf(0.0, _time_left - delta)
	_timer_label.text = "Temps restant : %d s" % int(ceil(_time_left))


func _lock(message: String) -> void:
	for b in _buttons:
		b.disabled = true
	_info.text = message


func _button(text: String, target_id: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 46)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(func() -> void:
		_lock("Vote enregistré : %s. En attente des autres…" % text)
		voted.emit(target_id))
	_buttons.append(button)
	return button


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	return label
