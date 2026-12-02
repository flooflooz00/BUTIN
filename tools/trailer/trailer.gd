extends SceneTree
## La bande-annonce de BUTIN, filmée dans le jeu lui-même.
##
## Usage (le Movie Maker de Godot enregistre chaque image, avec le son du jeu) :
##   Godot --path <projet> --write-movie build/trailer/butin.avi --fixed-fps 30
##         --resolution 1920x1080 -s res://tools/trailer/trailer.gd
## puis tools/trailer/encode.py (avec Blender) le convertit en .mp4.
##
## Chaque plan charge une carte, y place des braqueurs animés et une caméra de cinéma,
## déclenche un événement (vitrine, grue, nitro…) et affiche une légende au style BUTIN.

const FPS := 30.0

# (Chargés au démarrage, pas en tête de fichier : ils utilisent les autoloads du jeu.)
var StyleUi: Script
var CharacterRig: Script
var MusicScript: Script

var shots: Array = []
var shot := -1
var frame := 0
## Le temps écoulé dans le plan en cours, et celui de l'image d'avant (pour les « tops »).
var clock := 0.0
var prev_clock := 0.0
var scene: Node
var cam: Camera3D
var actors: Array = []
var music: Node
# L'habillage : légendes, fondu au noir, bandes.
var overlay: CanvasLayer
var caption: Label
var subtitle: Label
var logo: Control
var fade: ColorRect
var stripes: Array = []


func _initialize() -> void:
	# Toujours filmé en 1920 × 1080, même si la fenêtre est plus petite que ça.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
	root.content_scale_size = Vector2i(1920, 1080)
	StyleUi = load("res://ui/style_ui.gd")
	CharacterRig = load("res://player/character_rig.gd")
	MusicScript = load("res://core/music.gd")
	root.get_node("Profil").use_path("user://profil_bande_annonce.cfg")
	Engine.set_meta("skip_title", true)
	_build_overlay()
	music = MusicScript.new()
	music.boost_db = 9.0 # Dans la bande-annonce, la musique passe au premier plan.
	root.add_child.call_deferred(music)
	shots = [
		[4.0, _shot_logo], [4.5, _shot_villa_approach], [5.0, _shot_piano], [4.5, _shot_traitor],
		[4.0, _shot_jewelry], [5.0, _shot_museum], [6.5, _shot_port], [5.0, _shot_yacht],
		[3.8, _shot_nitro], [3.5, _shot_parrot], [5.0, _shot_escape], [4.5, _shot_hideout], [6.0, _shot_end],
	]


# --- Le déroulé ------------------------------------------------------------------

func _process(delta: float) -> bool:
	if shot < 0:
		_next_shot() # (à la première image : tout le jeu est en place)
		return false
	frame += 1
	prev_clock = clock
	clock += delta
	var t := clock
	var duration: float = shots[shot][0]
	# Fondu : on sort du noir au début, on y retourne juste avant la fin du plan.
	fade.color.a = clampf(1.0 - t / 0.25, 0.0, 1.0) + clampf((t - (duration - 0.2)) / 0.2, 0.0, 1.0)
	shots[shot][1].call(t, false)
	for a in actors:
		_move_actor(a, t)
	if t >= duration:
		_next_shot()
	return false


func _next_shot() -> void:
	shot += 1
	frame = 0
	clock = 0.0
	prev_clock = 0.0
	actors.clear()
	caption.text = ""
	subtitle.text = ""
	logo.visible = false
	if shot >= shots.size():
		quit()
		return
	shots[shot][1].call(0.0, true)


## Charge une scène (un casse sur le contrat donné, la planque ou l'accueil).
func _load(path: String, contract := "", own_camera := true) -> void:
	if scene:
		root.remove_child(scene)
		scene.free() # (tout de suite : l'ancienne carte ne doit pas gêner la nouvelle)
	if contract != "":
		root.get_node("Net").contract_id = contract
	scene = load(path).instantiate()
	root.add_child(scene)
	current_scene = scene
	# La musique de la bande-annonce continue d'un plan à l'autre : celle de la scène se tait.
	for n in scene.find_children("*", "", true, false):
		if n.is_in_group(&"musique") and n != music:
			n.set_process(false) # (sinon l'alarme de la scène relancerait sa musique)
			for player in n.find_children("*", "AudioStreamPlayer", true, false):
				(player as AudioStreamPlayer).stop()
				(player as AudioStreamPlayer).volume_db = -80.0
	for name in ["hud", "_hud", "_ui"]:
		var layer = scene.get(name)
		if layer is CanvasLayer:
			layer.visible = false
	var p = scene.get("player")
	if p:
		p.set_physics_process(false)
		p.global_position = Vector3(400.0, 60.0, 400.0)
	if not own_camera:
		return # (l'accueil a déjà sa caméra, qui se balance toute seule)
	cam = Camera3D.new()
	cam.fov = 60.0
	scene.add_child(cam)
	cam.current = true


func _heist(contract: String) -> Node:
	_load("res://scenes/main.tscn", contract)
	if scene.get("menu"):
		scene.menu.close()
	# Les vrais gardes et le chien restent hors champ (la mise en scène a ses propres acteurs),
	# et la zone de chargement verte ne s'affiche pas.
	for g in scene.guards:
		g.set_physics_process(false)
		g.global_position = Vector3(200.0 + scene.guards.find(g) * 3.0, 0.1, 200.0)
	if scene.dog:
		scene.dog.set_physics_process(false)
		scene.dog.global_position = Vector3(-200.0, 0.1, 200.0)
	scene.level.extraction_zone.visible = false
	return scene.level


## Caméra : glisse de a à b en regardant de la cible ta à la cible tb (adouci).
func _camera(t: float, duration: float, a: Vector3, b: Vector3, ta: Vector3, tb: Vector3) -> void:
	var k := smoothstep(0.0, 1.0, clampf(t / duration, 0.0, 1.0))
	cam.global_position = a.lerp(b, k)
	cam.look_at(ta.lerp(tb, k))


## Un braqueur (ou un garde) qui marche de a à b entre les instants t0 et t1.
func _actor(index: int, outfit: Array, a: Vector3, b: Vector3, t0 := 0.0, t1 := 99.0, held: Node3D = null,
		crouch := false, guard := false) -> Node3D:
	var rig: Node3D = CharacterRig.new()
	if guard:
		rig.setup_guard()
	else:
		rig.setup(index, outfit)
	scene.add_child(rig)
	rig.global_position = a
	var dir := b - a
	if dir.length() > 0.01:
		rig.rotation.y = atan2(-dir.x, -dir.z)
	actors.append({"rig": rig, "a": a, "b": b, "t0": t0, "t1": t1, "held": held, "crouch": crouch, "last": a, "guard": guard})
	return rig


func _move_actor(a: Dictionary, t: float) -> void:
	var rig: Node3D = a["rig"]
	var k := clampf((t - a["t0"]) / maxf(a["t1"] - a["t0"], 0.01), 0.0, 1.0)
	var pos: Vector3 = (a["a"] as Vector3).lerp(a["b"], k)
	var speed := pos.distance_to(a["last"]) / maxf(clock - prev_clock, 0.001)
	a["last"] = pos
	rig.global_position = pos
	rig.animate(maxf(clock - prev_clock, 0.001), speed, a["crouch"], a["held"], false, a["guard"])


## Vrai à l'image où le temps du plan franchit x secondes.
func _at(x: float) -> bool:
	return prev_clock < x and clock >= x


func _find(level: Node, name: String) -> RigidBody3D:
	for item in level.loot_items():
		if item.item_name == name:
			return item
	return null


func _say(text: String, sub := "") -> void:
	caption.text = text
	subtitle.text = sub
	for label in [caption, subtitle]:
		label.modulate.a = 0.0
		label.create_tween().tween_property(label, "modulate:a", 1.0, 0.35).set_delay(0.3)


# --- Les plans -------------------------------------------------------------------

func _shot_logo(t: float, setup: bool) -> void:
	if setup:
		_load("res://scenes/accueil.tscn", "", false)
		logo.visible = true
		logo.scale = Vector2(1.4, 1.4)
		logo.modulate.a = 0.0
		var tween := logo.create_tween()
		tween.tween_interval(0.5)
		tween.tween_property(logo, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(logo, "modulate:a", 1.0, 0.3)
		root.get_node("Sfx").play_ui("ui/confirmation", 0.0)


func _shot_villa_approach(t: float, setup: bool) -> void:
	if setup:
		_heist("villa")
		_say("VOUS PILLEZ ENSEMBLE.")
		for i in 3:
			_actor(i, [i * 2 % 10, i], Vector3(2.2 + i * 1.1, 0.05, 17.0 + i * 0.5), Vector3(-0.6 + i * 0.9, 0.05, 8.6 + i * 0.4), 0.0, 4.5)
	_camera(t, 4.5, Vector3(7.5, 1.4, 20.5), Vector3(4.8, 1.9, 15.5), Vector3(3.0, 1.3, 13.0), Vector3(0.5, 2.4, 5.5))


func _shot_piano(t: float, setup: bool) -> void:
	if setup:
		var level := _heist("villa")
		_say("VOUS PARTEZ AVEC CE QUE VOUS PORTEZ.")
		var piano := _find(level, "Piano à queue")
		piano.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		piano.freeze = true
		piano.set_meta("depart", piano.global_position)
		_actor(1, [1, 0], piano.global_position + Vector3(-1.2, -0.6, 0.0), piano.global_position + Vector3(1.2, -0.6, 1.0), 0.3, 5.0, piano)
		_actor(3, [5, 2], piano.global_position + Vector3(1.2, -0.6, 0.0), piano.global_position + Vector3(3.6, -0.6, 1.0), 0.3, 5.0, piano)
	var level = scene.level
	var piano := _find(level, "Piano à queue")
	var start: Vector3 = piano.get_meta("depart")
	var k := clampf((t - 0.3) / 4.7, 0.0, 1.0)
	piano.global_position = start + Vector3(2.4 * k, 0.15 + sin(t * 9.0) * 0.03, 1.0 * k)
	piano.rotation.z = sin(t * 4.0) * 0.04
	_camera(t, 5.0, Vector3(-0.6, 1.6, 0.6), Vector3(-0.2, 1.3, 1.4), start + Vector3(0.0, 0.3, 0.0), start + Vector3(2.4, 0.4, 1.0))


func _shot_traitor(t: float, setup: bool) -> void:
	if setup:
		_heist("villa")
		_say("… ET L'UN DE VOUS", "TRAVAILLE POUR LA POLICE.")
		for i in 4:
			var rig := _actor(i, [[0, 0], [1, 2], [2, 1], [6, 4]][i], Vector3(-1.8 + i * 1.2, 0.05, 9.5), Vector3(-1.8 + i * 1.2, 0.05, 9.5))
			rig.rotation.y = PI # Face à la caméra.
		var mark := Label3D.new()
		mark.name = "Soupcon"
		mark.text = "?"
		mark.font_size = 160
		mark.outline_size = 24
		mark.modulate = Color(1.0, 0.2, 0.15, 0.0)
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		scene.add_child(mark)
		mark.global_position = Vector3(-1.8 + 2 * 1.2, 2.6, 9.5)
	var mark: Label3D = scene.get_node("Soupcon")
	mark.modulate.a = clampf((t - 2.6) / 0.3, 0.0, 1.0)
	_camera(t, 4.5, Vector3(-4.0, 1.5, 13.6), Vector3(3.0, 1.4, 13.0), Vector3(-1.5, 1.2, 9.5), Vector3(1.2, 1.2, 9.5))


func _shot_jewelry(t: float, setup: bool) -> void:
	if setup:
		var level := _heist("bijouterie")
		_say("LA BIJOUTERIE", "★☆☆☆☆  ·  des vitrines à fracasser")
		var case_node: Node3D = level.get_node("Vitrine_0")
		var spot: Vector3 = case_node.global_position + Vector3(-1.0, 0.0, 0.5)
		_actor(0, [0, 0], spot, spot)
		(actors[0]["rig"] as Node3D).rotation.y = deg_to_rad(-65.0) # Tourné vers la vitrine.
	var level = scene.level
	var case_node: Node3D = level.get_node("Vitrine_0")
	if _at(1.6):
		case_node.call("_shatter", false)
		level.alarm.trigger("vitrine")
		music.intense = true
	var base := case_node.global_position
	_camera(t, 4.0, base + Vector3(2.4, 1.9, 2.6), base + Vector3(1.8, 1.6, 2.1), base + Vector3(-0.3, 0.8, 0.2), base + Vector3(-0.3, 0.8, 0.2))


func _shot_museum(t: float, setup: bool) -> void:
	if setup:
		_heist("musee")
		music.intense = false
		_say("LE MUSÉE", "★★★☆☆  ·  caméras, lasers, et une statue de 300 kg")
		_actor(2, [3, 1], Vector3(-6.5, 0.05, -4.0), Vector3(-1.5, 0.05, -4.0), 0.5, 4.8, null, true)
	_camera(t, 5.0, Vector3(-1.0, 0.9, -1.2), Vector3(1.5, 1.4, -1.0), Vector3(-4.0, 0.7, -4.0), Vector3(0.0, 1.6, -5.0))


func _shot_port(t: float, setup: bool) -> void:
	if setup:
		var level := _heist("entrepot")
		_say("L'ENTREPÔT DU PORT", "★★★★☆  ·  grue, chariot élévateur, conteneur de montres")
		var crane = level.crane
		var box = level.watch_container
		crane.hook = Vector3(box.global_position.x, 6.6, box.global_position.z)
		crane.load_body = box
		var lift = level.forklift
		lift.global_position = Vector3(5.5, 0.05, 7.6)
		lift.fork_height = 0.5
		var pallet := _find(level, "Palette de téléphones")
		pallet.global_position = lift.call("_fork_point") + Vector3(0.0, 0.75, 0.0)
		lift.call("_set_load", pallet)
		_actor(4, [7, 3], lift.seat_position(), lift.seat_position(), 0.0, 99.0, null, true)
	var level = scene.level
	var crane = level.crane
	var box = level.watch_container
	if t < 2.2:
		crane.hook = crane.hook.move_toward(Vector3(box.global_position.x, 9.8, -1.0), 2.0 * (clock - prev_clock))
	else:
		crane.hook = crane.hook.move_toward(Vector3(8.5, 9.8, 3.0), 2.6 * (clock - prev_clock))
	var lift = level.forklift
	lift.global_position = Vector3(5.5, 0.05, 7.6).lerp(Vector3(0.5, 0.05, 7.6), clampf(t / 6.5, 0.0, 1.0))
	(actors[0]["rig"] as Node3D).global_position = lift.seat_position()
	actors[0]["a"] = lift.seat_position()
	actors[0]["b"] = lift.seat_position()
	_camera(t, 6.5, Vector3(-2.5, 1.6, 12.0), Vector3(-0.5, 2.6, 12.5), Vector3(5.0, 1.8, 6.0), Vector3(10.0, 6.0, 1.0))


func _shot_yacht(t: float, setup: bool) -> void:
	if setup:
		_heist("yacht")
		_say("LE YACHT", "★★★★★  ·  ça tangue, ça glisse")
		_actor(0, [0, 0], Vector3(-7.0, 0.05, 9.0), Vector3(-7.0, 0.25, 2.5), 0.4, 4.5)
		_actor(5, [4, 5], Vector3(-6.0, 0.05, 10.5), Vector3(-6.2, 0.25, 3.0), 0.8, 5.0)
	_camera(t, 5.0, Vector3(-10.5, 4.2, 12.5), Vector3(-6.5, 3.8, 11.5), Vector3(-6.0, 0.8, 2.0), Vector3(0.0, 1.4, 0.0))


func _shot_nitro(t: float, setup: bool) -> void:
	if setup:
		var level := _heist("entrepot")
		_say("")
		var nitro := _find(level, "Bouteille de nitro")
		nitro.set("_hit_cooldown", 0.0)
		for g in scene.guards:
			if g.global_position.distance_to(Vector3(-9.8, 0.0, -5.0)) < 6.0:
				g.global_position = Vector3(-9.8, 0.1, -4.2) # Un garde mal placé…
	var level = scene.level
	var nitro := _find(level, "Bouteille de nitro")
	if _at(0.9):
		nitro.set("_hit_cooldown", 0.0)
		nitro.linear_velocity = Vector3(0.0, 1.0, 3.2) # Elle glisse de l'étagère…
	if _at(1.15):
		_say("BOUM.")
	_camera(t, 3.8, Vector3(-9.3, 1.5, -2.0), Vector3(-9.6, 1.7, -1.6), Vector3(-9.8, 2.2, -7.0), Vector3(-9.8, 0.8, -6.0))


func _shot_parrot(t: float, setup: bool) -> void:
	if setup:
		var level := _heist("villa")
		_say("")
		var cage := _find(level, "Perroquet du notaire")
		cage.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		cage.freeze = true
		_actor(2, [2, 0], Vector3(6.8, 0.05, 3.7), Vector3(4.4, 0.05, 4.9), 0.0, 3.5, cage)
	var level = scene.level
	var cage := _find(level, "Perroquet du notaire")
	var rig: Node3D = actors[0]["rig"]
	cage.global_position = rig.global_position + rig.global_transform.basis * Vector3(0.0, 1.05, -0.7)
	if _at(0.7):
		cage.call("_squawk", "AU VOLEUR !")
	if _at(2.2):
		cage.call("_squawk", "ALERTE ! ALERTE !")
	_camera(t, 3.5, Vector3(4.6, 1.6, 0.9), Vector3(4.2, 1.5, 1.3), Vector3(6.4, 1.2, 3.8), Vector3(4.6, 1.2, 4.8))


func _shot_escape(t: float, setup: bool) -> void:
	if setup:
		var level := _heist("villa")
		_say("L'ALARME SONNE ?", "FONCEZ À LA CAMIONNETTE !")
		level.alarm.trigger("vitre")
		music.intense = true
		for i in 3:
			_actor(i, [[0, 0], [1, 2], [6, 4]][i], Vector3(-1.0 + i * 0.9, 0.05, 7.2), Vector3(-0.8 + i * 0.7, 0.05, 13.2), 0.1 + i * 0.25, 3.0 + i * 0.25)
		_actor(0, [], Vector3(0.0, 0.05, 6.8), Vector3(0.2, 0.05, 11.0), 1.2, 5.0, null, false, true)
	_camera(t, 5.0, Vector3(3.5, 0.6, 15.5), Vector3(2.4, 0.9, 15.0), Vector3(0.0, 1.2, 9.0), Vector3(0.0, 1.0, 11.5))


func _shot_hideout(t: float, setup: bool) -> void:
	if setup:
		_load("res://scenes/planque.tscn")
		music.intense = false
		_say("VOTRE PLANQUE", "équipement  ·  tenues  ·  trophées  ·  5 contrats")
		var outfits := [[0, 0], [2, 3], [6, 4], [5, 1]]
		for i in 4:
			var rig := _actor(i, outfits[i], Vector3(-2.6 + i * 1.15, 0.05, 1.6), Vector3(-2.6 + i * 1.15, 0.05, 1.6))
			rig.rotation.y = PI
	_camera(t, 4.5, Vector3(-3.6, 1.5, 4.2), Vector3(1.2, 1.7, 4.0), Vector3(-1.6, 1.1, 1.6), Vector3(-0.6, 1.1, 1.6))


func _shot_end(t: float, setup: bool) -> void:
	if setup:
		_load("res://scenes/accueil.tscn", "", false)
		music.intense = false
		logo.visible = true
		logo.modulate.a = 0.0
		logo.create_tween().tween_property(logo, "modulate:a", 1.0, 0.5).set_delay(0.3)
		_say("", "Braquage en coopération  ·  2 à 6 joueurs  ·  PC")


# --- L'habillage -------------------------------------------------------------------

func _build_overlay() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 100
	root.add_child.call_deferred(overlay)
	var base := Control.new()
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.theme = StyleUi.theme()
	overlay.add_child(base)
	# Bandes noires de cinéma, et un filet « chantier » jaune et noir.
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size = Vector2(0, 70)
		if not top:
			bar.offset_top = -70
		bar.offset_bottom = 70 if top else 0
		base.add_child(bar)
		var stripe: Control = StyleUi.stripes_bar(10)
		stripe.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		stripe.offset_top = 70 if top else -80
		stripe.offset_bottom = 80 if top else -70
		base.add_child(stripe)
	caption = _caption_label(84, StyleUi.JAUNE)
	caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -330
	caption.offset_bottom = -220
	base.add_child(caption)
	subtitle = _caption_label(42, StyleUi.BLANC)
	subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle.offset_top = -215
	subtitle.offset_bottom = -150
	base.add_child(subtitle)
	# Le logo : le sac de butin et « BUTIN ».
	logo = CenterContainer.new()
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.pivot_offset = Vector2(960, 540)
	base.add_child(logo)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	logo.add_child(row)
	var icon := TextureRect.new()
	icon.texture = load("res://icon.png")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(260, 260)
	row.add_child(icon)
	row.add_child(StyleUi.title_label(250))
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.add_child(fade)


func _caption_label(size: int, color: Color) -> Label:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", StyleUi.NOIR)
	label.add_theme_constant_override("outline_size", int(size * 0.2))
	label.add_theme_color_override("font_shadow_color", StyleUi.NOIR)
	label.add_theme_constant_override("shadow_offset_x", int(size * 0.06))
	label.add_theme_constant_override("shadow_offset_y", int(size * 0.06))
	return label
