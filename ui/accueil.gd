extends "res://levels/level_base.gd"
## L'écran d'accueil de BUTIN (le menu principal), au lancement du jeu.
##
## Derrière les menus, un petit décor en 3D : la bande devant sa planque, la nuit,
## la camionnette chargée de butin, sous l'enseigne néon. La caméra se balance doucement.
## (On réutilise les outils de construction des cartes : blocs, lumières, modèles.)

const StyleUi := preload("res://ui/style_ui.gd")
const OptionsBox := preload("res://ui/options_box.gd")
const CharacterRig := preload("res://player/character_rig.gd")
const MusicScript := preload("res://core/music.gd")
const PostFxScript := preload("res://core/post_fx.gd")
const PLANQUE_SCENE := "res://scenes/planque.tscn"
const VERSION := "version 1.0"

var _camera: Camera3D
var _rigs: Array = []
var _time := 0.0
var _neon: Label3D
var _bag: Node3D
# Interface.
var _ui: CanvasLayer
var _main_buttons: VBoxContainer
var _side: PanelContainer
var _side_box: VBoxContainer
var _status: Label
var _name_field: LineEdit
var _address_field: LineEdit


func _init() -> void:
	surface_patterns = {
		Color(0.13, 0.13, 0.15): ["asphalt", 2.0], Color(0.38, 0.38, 0.4): ["pavers", 1.0],
		Color(0.38, 0.2, 0.16): ["brick", 1.0], Color(0.5, 0.52, 0.55): ["metal", 0.8],
		Color(0.3, 0.27, 0.24): ["concrete", 2.0], Color(0.45, 0.32, 0.22): ["brick", 1.0],
	}


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	seed(42)
	_build_world()
	_build_scene()
	add_child(PostFxScript.new())
	var music := MusicScript.new()
	music.add_to_group(&"musique")
	add_child(music)
	_build_ui()
	Net.status_changed.connect(func(text: String) -> void:
		if _status:
			_status.text = text)


func _process(delta: float) -> void:
	_time += delta
	# La caméra se balance lentement, comme portée à l'épaule.
	_camera.position = Vector3(4.6 + sin(_time * 0.17) * 0.5, 1.75 + sin(_time * 0.23) * 0.08, 6.4)
	_camera.look_at(Vector3(-2.3 + sin(_time * 0.11) * 0.2, 1.2, -0.6))
	for i in _rigs.size():
		_rigs[i].animate(delta, 0.0, i == 2, null)
	# L'enseigne néon grésille de temps en temps.
	_neon.modulate.a = 0.35 if fmod(_time, 5.3) < 0.09 or fmod(_time + 1.7, 7.1) < 0.06 else 1.0
	_bag.rotation.y = sin(_time * 0.6) * 0.25


# --- Le décor --------------------------------------------------------------------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.75)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.28)
	env.fog_density = 0.02
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-40.0, 40.0, 0.0)
	add_child(moon)
	_camera = Camera3D.new()
	_camera.fov = 55.0
	add_child(_camera)
	_camera.current = true


func _build_scene() -> void:
	# La rue et le trottoir.
	_block(Vector3(60.0, 0.2, 40.0), Vector3(0.0, -0.1, 0.0), Color(0.13, 0.13, 0.15)).set_meta("surface", "concrete")
	_block(Vector3(60.0, 0.15, 3.0), Vector3(0.0, 0.075, -2.6), Color(0.38, 0.38, 0.4)).set_meta("surface", "concrete")
	for i in 8:
		_block(Vector3(1.8, 0.01, 0.15), Vector3(-12.0 + i * 4.0, 0.005, 3.5), Color(0.85, 0.82, 0.7), 0.9, false)
	# La façade de la planque : briques, grand rideau de garage à moitié levé.
	var brick := Color(0.38, 0.2, 0.16)
	_block(Vector3(5.0, 6.0, 0.4), Vector3(-5.5, 3.0, -4.2), brick)
	_block(Vector3(5.0, 6.0, 0.4), Vector3(3.5, 3.0, -4.2), brick)
	_block(Vector3(4.0, 2.4, 0.4), Vector3(-1.0, 4.8, -4.2), brick)
	_block(Vector3(4.0, 1.6, 0.12), Vector3(-1.0, 2.8, -4.05), Color(0.5, 0.52, 0.55), 0.5) # Le rideau métallique
	for i in 5:
		_block(Vector3(4.0, 0.04, 0.02), Vector3(-1.0, 2.1 + i * 0.32, -3.98), Color(0.32, 0.33, 0.36), 0.5, false)
	# L'intérieur du garage, éclairé d'une lumière chaude.
	_block(Vector3(4.0, 0.05, 4.0), Vector3(-1.0, 0.02, -6.4), Color(0.3, 0.27, 0.24))
	_block(Vector3(4.0, 4.0, 0.2), Vector3(-1.0, 2.0, -8.4), Color(0.45, 0.32, 0.22))
	Props.place(self, "butin_props/workbench", Vector3(-1.6, 0.05, -7.8), 0.0, 1.0)
	Props.place(self, "butin_props/shelf", Vector3(0.4, 0.05, -8.0), 0.0, 1.0)
	var inside := OmniLight3D.new()
	inside.position = Vector3(-1.0, 2.2, -6.0)
	inside.light_color = Color(1.0, 0.7, 0.4)
	inside.light_energy = 2.5
	inside.omni_range = 7.0
	inside.shadow_enabled = true
	add_child(inside)
	# L'enseigne néon « BUTIN » au-dessus du rideau.
	_neon = Label3D.new()
	_neon.text = "BUTIN"
	_neon.font_size = 220
	_neon.outline_size = 0
	_neon.modulate = Color(1.0, 0.75, 0.1)
	_neon.position = Vector3(-1.0, 4.7, -3.95)
	add_child(_neon)
	var neon_light := OmniLight3D.new()
	neon_light.position = Vector3(-1.0, 4.6, -3.2)
	neon_light.light_color = Color(1.0, 0.72, 0.15)
	neon_light.light_energy = 2.0
	neon_light.omni_range = 6.0
	add_child(neon_light)
	# Un réverbère.
	_block(Vector3(0.14, 4.5, 0.14), Vector3(5.2, 2.25, -1.6), Color(0.15, 0.15, 0.17), 0.6)
	_block(Vector3(0.8, 0.12, 0.3), Vector3(4.9, 4.5, -1.6), Color(0.15, 0.15, 0.17), 0.6)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(4.6, 4.4, -1.6)
	lamp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	lamp.light_color = Color(1.0, 0.85, 0.6)
	lamp.light_energy = 6.0
	lamp.spot_range = 8.0
	lamp.spot_angle = 40.0
	lamp.shadow_enabled = true
	add_child(lamp)
	# La camionnette, portes arrière vers le garage, chargée de butin.
	Props.place(self, "butin_props/van", Vector3(-1.2, 0.04, 0.4), 15.0, 1.0)
	Props.place(self, "butin_loot/safe", Vector3(1.0, 0.05, -1.4), -20.0, 1.0)
	Props.place(self, "butin_loot/painting", Vector3(1.75, 0.45, -1.75), 10.0, 1.0, false)
	Props.place(self, "butin_loot/vase", Vector3(0.3, 0.05, -2.0), 0.0, 1.0)
	Props.place(self, "butin_loot/television", Vector3(-3.6, 0.05, -2.3), 30.0, 1.0)
	for i in 4:
		Props.place(self, "butin_loot/cash", Vector3(2.1 + i * 0.12, 0.05 + i * 0.05, 0.9), randf() * 60.0, 1.0, false)
	# Le gros sac de butin (le logo du jeu), posé devant la bande.
	_bag = Props.place(self, "butin_props/logoBag", Vector3(2.2, 0.05, 1.6), -25.0, 1.0)
	# La bande : trois braqueurs (couleurs des joueurs 1, 2, 3).
	for spot in [[Vector3(3.2, 0.0, 0.9), -150.0, 0], [Vector3(1.3, 0.0, 2.7), -125.0, 1], [Vector3(1.1, 0.0, 1.2), -100.0, 2]]:
		var rig: Node3D = CharacterRig.new()
		rig.setup(spot[2])
		rig.position = spot[0]
		rig.rotation_degrees.y = spot[1]
		add_child(rig)
		_rigs.append(rig)


# --- L'interface -----------------------------------------------------------------

func _build_ui() -> void:
	_ui = CanvasLayer.new()
	add_child(_ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = StyleUi.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(root)
	# Un dégradé sombre à gauche, pour que les menus se lisent bien sur le décor.
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.0, 0.0, 0.02, 0.85))
	gradient.set_color(1, Color(0.0, 0.0, 0.02, 0.0))
	var gradient_tex := GradientTexture2D.new()
	gradient_tex.gradient = gradient
	shade.texture = gradient_tex
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 760
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	for top in [true, false]:
		var bar := StyleUi.stripes_bar(24)
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		if not top:
			bar.offset_top = -24
		root.add_child(bar)

	# Le logo : le sac de butin et « BUTIN » en grosses lettres.
	var column := VBoxContainer.new()
	column.position = Vector2(70, 60)
	column.add_theme_constant_override("separation", 14)
	root.add_child(column)
	var logo_row := HBoxContainer.new()
	logo_row.add_theme_constant_override("separation", 6)
	column.add_child(logo_row)
	var icon := TextureRect.new()
	icon.texture = load("res://icon.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(110, 110)
	logo_row.add_child(icon)
	var title := StyleUi.title_label(104)
	logo_row.add_child(title)
	var tagline := Label.new()
	tagline.text = "Vous pillez ensemble. Vous partez avec ce que vous portez."
	tagline.add_theme_font_size_override("font_size", 21)
	tagline.add_theme_color_override("font_color", StyleUi.JAUNE_CLAIR)
	column.add_child(tagline)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	column.add_child(spacer)

	_main_buttons = VBoxContainer.new()
	_main_buttons.add_theme_constant_override("separation", 13)
	column.add_child(_main_buttons)
	_main_buttons.add_child(_big_button("JOUER SEUL", _on_solo))
	_main_buttons.add_child(_big_button("MULTIJOUEUR", _show_multiplayer))
	_main_buttons.add_child(_big_button("OPTIONS", _show_options))
	_main_buttons.add_child(_big_button("CRÉDITS", _show_credits))
	_main_buttons.add_child(_big_button("QUITTER", func() -> void: get_tree().quit()))

	# Le panneau de droite (multijoueur, options, crédits), caché au départ.
	_side = PanelContainer.new()
	_side.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_side.custom_minimum_size = Vector2(600, 0)
	_side.offset_left = -680
	_side.offset_right = -80
	_side.offset_top = -250
	_side.offset_bottom = 250
	_side.grow_vertical = Control.GROW_DIRECTION_BOTH
	_side.visible = false
	root.add_child(_side)
	_side_box = VBoxContainer.new()
	_side_box.add_theme_constant_override("separation", 12)
	_side.add_child(_side_box)

	# En bas : le magot de la planque, et la version du jeu.
	var stats := Label.new()
	stats.text = "Ton magot : %d $   ·   Casses réussis : %d   ·   Meilleur coup : %d $" % [Profil.money, Profil.heists_won, Profil.best_heist]
	stats.add_theme_font_size_override("font_size", 17)
	stats.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	stats.position = Vector2(70, -62)
	stats.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(stats)
	var version := Label.new()
	version.text = VERSION
	version.add_theme_font_size_override("font_size", 15)
	version.add_theme_color_override("font_color", Color(0.7, 0.72, 0.8))
	version.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	version.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = -200
	version.offset_right = -30
	version.offset_top = -62
	version.offset_bottom = -36
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(version)
	# Message laissé par une partie précédente (l'hôte est parti…).
	if Engine.has_meta("net_message"):
		_show_message(str(Engine.get_meta("net_message")))
		Engine.remove_meta("net_message")

	# Entrée en scène : le logo tombe, les boutons glissent depuis la gauche.
	title.pivot_offset = Vector2(160, 70)
	title.scale = Vector2(1.6, 1.6)
	title.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(title, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(title, "modulate:a", 1.0, 0.2)
	for i in _main_buttons.get_child_count():
		var button: Control = _main_buttons.get_child(i)
		button.modulate.a = 0.0
		var slide := create_tween()
		slide.tween_interval(0.2 + i * 0.07)
		slide.tween_property(button, "modulate:a", 1.0, 0.18)


func _big_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 54)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override("font_size", 27)
	button.pressed.connect(action)
	StyleUi.juice(button)
	return button


func _small_button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	StyleUi.juice(button)
	return button


func _heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", StyleUi.JAUNE)
	label.add_theme_constant_override("outline_size", 10)
	return label


func _text(text: String, size := 17, color := Color(0.85, 0.87, 0.95)) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## Vide le panneau de droite et l'affiche avec un titre.
func _open_side(title: String) -> void:
	for child in _side_box.get_children():
		child.queue_free()
	_status = null
	_side_box.add_child(StyleUi.stripes_bar(14))
	_side_box.add_child(_heading(title))
	_side.visible = true
	_side.modulate.a = 0.0
	_side.create_tween().tween_property(_side, "modulate:a", 1.0, 0.15)


func _close_side() -> void:
	_side.visible = false


func _show_message(text: String) -> void:
	_open_side("Oups")
	_side_box.add_child(_text(text, 20, Color(1.0, 0.7, 0.45)))
	_side_box.add_child(_small_button("D'accord", _close_side))


func _show_multiplayer() -> void:
	_open_side("Multijoueur")
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	var name_label := _text("Ton pseudo", 19, StyleUi.BLANC)
	name_label.custom_minimum_size = Vector2(130, 0)
	name_row.add_child(name_label)
	_name_field = LineEdit.new()
	_name_field.text = Settings.player_name
	_name_field.max_length = 16
	_name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_field)
	_side_box.add_child(name_row)
	_side_box.add_child(_small_button("Héberger : tes amis te rejoignent à ta planque", _on_host))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 12)
	_address_field = LineEdit.new()
	_address_field.text = Settings.join_address
	_address_field.placeholder_text = "Adresse IP de l'hôte"
	_address_field.max_length = 64
	_address_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_child(_address_field)
	var join := _small_button("Rejoindre", _on_join)
	join.custom_minimum_size.x = 170
	join_row.add_child(join)
	_side_box.add_child(join_row)
	_status = _text("", 18, Color(1.0, 0.75, 0.4))
	_side_box.add_child(_status)
	_side_box.add_child(_text("De 2 à 6 joueurs, sur le même réseau (la même box, ou un réseau virtuel comme Radmin VPN).\n"
		+ "L'hôte voit son adresse à la planque. Sur le même PC : 127.0.0.1\n"
		+ "À partir de 4 joueurs, l'un de vous est secrètement la balance…"))
	_side_box.add_child(_small_button("Retour", _close_side))


func _show_options() -> void:
	_open_side("Options")
	_side_box.add_child(OptionsBox.new())
	_side_box.add_child(_text("Commandes : ZQSD bouger · Espace sauter · Maj courir · Ctrl s'accroupir\n"
		+ "Clic gauche porter (les petits objets vont dans le sac) · Clic droit lancer\n"
		+ "E utiliser · F partir (dans la zone verte) · Échap menu", 16))
	_side_box.add_child(_small_button("Retour", _close_side))


func _show_credits() -> void:
	_open_side("Crédits")
	_side_box.add_child(_text("BUTIN, un jeu de braquage entre amis.", 20, StyleUi.BLANC))
	_side_box.add_child(_text("Idée, conception et direction : Sylvain\n"
		+ "Programmation, modèles 3D et musique : faits maison, avec l'aide de Claude (Anthropic)\n"
		+ "Moteur : Godot Engine 4 (godotengine.org, licence MIT)\n"
		+ "Modèles 3D : 100 % originaux, construits avec Blender\n"
		+ "Sons : packs « Impact Sounds » et « Interface Sounds » de Kenney (kenney.nl), domaine public (CC0)\n"
		+ "Musique, sirène et aboiements : calculés par le jeu lui-même", 17))
	_side_box.add_child(_text("Merci d'avoir joué. Ne braquez rien en vrai !", 18, StyleUi.JAUNE_CLAIR))
	_side_box.add_child(_small_button("Retour", _close_side))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _side.visible:
		get_viewport().set_input_as_handled()
		_close_side()


# --- Les actions -----------------------------------------------------------------

func _on_solo() -> void:
	Net.leave()
	_go_to_planque()


func _on_host() -> void:
	_save_fields()
	if Net.host_game():
		_go_to_planque()


func _on_join() -> void:
	_save_fields()
	# Une fois connecté, l'hôte nous envoie à sa planque tout seul.
	Net.join_game(_address_field.text)


func _save_fields() -> void:
	if _name_field:
		Settings.player_name = _name_field.text.strip_edges().left(16)
		if Settings.player_name == "":
			Settings.player_name = "Joueur"
	if _address_field:
		Settings.join_address = _address_field.text.strip_edges()
	Settings.save()
	Net.my_name = Settings.player_name


func _go_to_planque() -> void:
	get_tree().change_scene_to_file(PLANQUE_SCENE)
