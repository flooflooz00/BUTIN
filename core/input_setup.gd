extends Node
## Crée les commandes au démarrage.
## On utilise les touches PHYSIQUES : W/A/S/D sur un clavier QWERTY = Z/Q/S/D sur un clavier AZERTY.


func _ready() -> void:
	_add_key("move_forward", KEY_W)
	_add_key("move_back", KEY_S)
	_add_key("move_left", KEY_A)
	_add_key("move_right", KEY_D)
	_add_key("jump", KEY_SPACE)
	_add_key("sprint", KEY_SHIFT)
	_add_key("crouch", KEY_CTRL)
	_add_key("extract", KEY_F)
	_add_key("interact", KEY_E)
	# Les pouvoirs de la balance (touches 1, 2, 3 de la rangée du haut).
	_add_key("power_sms", KEY_1)
	_add_key("power_trap", KEY_2)
	_add_key("power_sabotage", KEY_3)
	_add_key("restart", KEY_ENTER)
	_add_mouse("grab", MOUSE_BUTTON_LEFT)
	_add_mouse("throw", MOUSE_BUTTON_RIGHT)


func _ensure(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _add_key(action: StringName, key: Key) -> void:
	_ensure(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = key
	InputMap.action_add_event(action, ev)


func _add_mouse(action: StringName, button: MouseButton) -> void:
	_ensure(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
