extends CanvasLayer
## Une fenêtre qui s'ouvre par-dessus le jeu (tableau des contrats, établi…).
## Pendant qu'elle est ouverte, la souris est libre et le joueur ne bouge plus.
## Échap ou le bouton « Fermer » la referment.

signal closed

var box: VBoxContainer
var _player: Node


## player : le joueur local (il ne bouge plus tant que la fenêtre est ouverte).
func open_for(player: Node, title: String) -> void:
	layer = 15
	_player = player
	if _player:
		_player.set_physics_process(false)
	var panel := ColorRect.new()
	panel.color = Color(0.02, 0.03, 0.08, 0.82)
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.add_child(center)
	box = VBoxContainer.new()
	box.custom_minimum_size = Vector2(760, 0)
	box.add_theme_constant_override("separation", 8)
	center.add_child(box)
	box.add_child(label(title, 34, Color(1.0, 0.8, 0.25)))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	if _player and is_instance_valid(_player):
		_player.set_physics_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		close()


func label(text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	return l


func button(text: String, action: Callable, width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 42)
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	return b
