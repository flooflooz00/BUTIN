extends "res://ui/overlay.gd"
## La penderie de la planque : on y choisit la couleur de sa salopette et de sa cagoule.
## Un aperçu du braqueur tourne sur lui-même. Les couleurs verrouillées se débloquent
## avec les casses réussis.

const Outfits := preload("res://core/outfits.gd")
const CharacterRig := preload("res://player/character_rig.gd")

var _rig: Node3D
var _grids := {}
var _model_index := 0


func open(player: Node) -> void:
	open_for(player, "LA PENDERIE")
	_model_index = int(player.get("_model_index")) if player else 0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	# L'aperçu : un petit monde 3D à part, avec le braqueur qui tourne.
	var view_box := SubViewportContainer.new()
	view_box.stretch = true
	view_box.custom_minimum_size = Vector2(260, 340)
	row.add_child(view_box)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view_box.add_child(view)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.2, 3.2)
	camera.fov = 40.0
	view.add_child(camera)
	camera.look_at(Vector3(0.0, 0.95, 0.0))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
	light.light_energy = 1.2
	view.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.7)
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	view.add_child(env)
	_rig = CharacterRig.new()
	view.add_child(_rig)
	_rig.setup(_model_index, Profil.outfit)
	_rig.rotation_degrees.y = 200.0
	# Les couleurs.
	var choices := VBoxContainer.new()
	choices.add_theme_constant_override("separation", 10)
	choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(choices)
	for part in [["Salopette", Outfits.SALOPETTES, 0], ["Cagoule", Outfits.CAGOULES, 1]]:
		choices.add_child(label(part[0], 22, Color(1.0, 0.85, 0.3), HORIZONTAL_ALIGNMENT_LEFT))
		var grid := GridContainer.new()
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		choices.add_child(grid)
		_grids[part[2]] = [grid, part[1]]
	choices.add_child(label("Casses réussis : %d — de nouvelles couleurs se débloquent au fil des casses." % Profil.heists_won,
		14, Color(0.75, 0.78, 0.9), HORIZONTAL_ALIGNMENT_LEFT))
	box.add_child(button("Fermer (Échap)", close))
	_refresh()


func _process(delta: float) -> void:
	if _rig:
		_rig.rotation.y += delta * 0.8
		_rig.animate(delta, 0.0, false, null)


func _refresh() -> void:
	for slot in _grids:
		var grid: GridContainer = _grids[slot][0]
		var list: Array = _grids[slot][1]
		for child in grid.get_children():
			child.queue_free()
		for i in list.size():
			var entry: Dictionary = list[i]
			var swatch := Button.new()
			swatch.custom_minimum_size = Vector2(64, 48)
			var available := Outfits.unlocked(entry, Profil.heists_won)
			var chosen: bool = int(Profil.outfit[slot]) == i
			var style := StyleBoxFlat.new()
			style.bg_color = entry["color"] if available else Color(0.2, 0.2, 0.22)
			style.set_corner_radius_all(8)
			style.set_border_width_all(5 if chosen else 3)
			style.border_color = Color.WHITE if chosen else Color(0.05, 0.05, 0.06)
			for state in ["normal", "hover", "pressed", "disabled", "focus"]:
				swatch.add_theme_stylebox_override(state, style)
			if available:
				swatch.tooltip_text = entry["name"]
				var index := i
				var which: int = slot
				swatch.pressed.connect(func() -> void:
					var outfit: Array = Profil.outfit.duplicate()
					outfit[which] = index
					Net.set_outfit(outfit)
					_rig.apply_outfit(outfit)
					Sfx.play_ui("ui/select", -6.0)
					_refresh())
			else:
				swatch.disabled = true
				swatch.text = "%d" % int(entry["unlock"])
				swatch.add_theme_color_override("font_disabled_color", Color(0.85, 0.85, 0.9))
				swatch.tooltip_text = "%s : débloquée après %d casses réussis" % [entry["name"], int(entry["unlock"])]
			grid.add_child(swatch)
