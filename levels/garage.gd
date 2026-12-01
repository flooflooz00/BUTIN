extends "res://levels/level_base.gd"
## La planque : le garage de la bande, entre deux casses.
##
## Plan (14 × 10 m, centré sur l'origine) : la porte roulante au sud, la camionnette garée
## face à elle, le tableau des contrats sur le mur ouest, l'établi et l'étagère d'équipement
## au nord sous le néon « BUTIN », le mur des trophées et le coin canapé à l'ouest.

const Contracts := preload("res://core/contracts.gd")

const W := 14.0
const D := 10.0
const H := 3.6
const BRICK := Color(0.38, 0.22, 0.17)
const CONCRETE := Color(0.42, 0.42, 0.44)

## Les points où l'on interagit (touche E), avec leur nom.
var spots := {}
var board_label: Label3D
var trophy_label: Label3D
var _equipment_slots := {}


func _init() -> void:
	surface_patterns = {
		BRICK: ["brick", 1.0], CONCRETE: ["concrete", 2.5], Color(0.3, 0.3, 0.32): ["concrete", 2.0],
		Color(0.55, 0.57, 0.6): ["metal", 1.0],
	}
	player_spawn = Vector3(-1.5, 0.1, 2.5)
	player_spawn_yaw = 0.0


func _ready() -> void:
	seed(424242)
	_build_room()
	_build_board()
	_build_bench()
	_build_trophies()
	_build_lounge()
	# La camionnette, garée face à la porte roulante.
	Props.place(self, "butin_props/van", Vector3(3.5, 0.04, 0.6), 0.0, 1.0)
	spots["van"] = Vector3(3.5, 0.1, -1.9)
	refresh_equipment()
	refresh_trophies()


func _build_room() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.5, 0.6)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.ssao_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.06
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	_block(Vector3(W, 0.2, D), Vector3(0.0, -0.1, 0.0), CONCRETE, 0.95).set_meta("surface", "concrete")
	_block(Vector3(W, 0.2, D), Vector3(0.0, H + 0.1, 0.0), Color(0.3, 0.3, 0.32))
	for wall in [[Vector3(W, H, 0.3), Vector3(0, H / 2, -D / 2)], [Vector3(0.3, H, D), Vector3(-W / 2, H / 2, 0)],
			[Vector3(0.3, H, D), Vector3(W / 2, H / 2, 0)], [Vector3(4.0, H, 0.3), Vector3(-5.0, H / 2, D / 2)],
			[Vector3(4.0, H, 0.3), Vector3(5.0, H / 2, D / 2)], [Vector3(6.0, 0.9, 0.3), Vector3(0, H - 0.45, D / 2)]]:
		_block(wall[0], wall[1], BRICK, 0.95)
	# Joints de briques : quelques lignes claires sur les murs.
	for i in 8:
		var y := 0.4 + i * 0.42
		_block(Vector3(W - 0.4, 0.03, 0.01), Vector3(0, y, -D / 2 + 0.16), Color(0.62, 0.55, 0.5), 0.9, false)
	# La porte roulante (fermée), avec ses lattes.
	_block(Vector3(6.0, H - 0.9, 0.12), Vector3(0, (H - 0.9) / 2, D / 2 - 0.05), Color(0.55, 0.57, 0.6), 0.5)
	for i in 10:
		_block(Vector3(5.9, 0.04, 0.03), Vector3(0, 0.2 + i * 0.27, D / 2 - 0.13), Color(0.4, 0.42, 0.45), 0.5, false)
	# Lignes jaunes au sol, pour la place de la camionnette.
	for x in [2.0, 5.0]:
		_block(Vector3(0.1, 0.01, 5.0), Vector3(x, 0.006, 0.6), Color(1.0, 0.7, 0.0), 0.8, false)
	# Plafonniers.
	for pos in [Vector3(-3.5, 0, -1.5), Vector3(3.5, 0, -1.5), Vector3(-3.5, 0, 2.5), Vector3(3.5, 0, 2.5)]:
		var lamp := Props.place(self, "butin_props/lampSquareCeiling", Vector3(pos.x, H - 0.5, pos.z), 0.0, 1.0, false)
		Props.no_shadows(lamp)
		_light(Vector3(pos.x, H - 0.6, pos.z), 1.4, 8.0, pos.x < 0.0)
	# Le néon « BUTIN » au-dessus de l'établi.
	var neon := Label3D.new()
	neon.text = "BUTIN"
	neon.font_size = 220
	neon.outline_size = 0
	neon.modulate = Color(1.0, 0.75, 0.1)
	neon.position = Vector3(-0.5, 2.85, -D / 2 + 0.17)
	add_child(neon)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.7, 0.2)
	glow.light_energy = 1.2
	glow.omni_range = 4.0
	glow.position = Vector3(-0.5, 2.8, -D / 2 + 0.8)
	add_child(glow)


func _build_board() -> void:
	# Le tableau des contrats, sur le mur ouest.
	_furniture("contractBoard", -W / 2 + 0.2, -1.2, 90.0, 0.9, false)
	spots["board"] = Vector3(-W / 2 + 1.2, 0.1, -1.2)
	board_label = Label3D.new()
	board_label.font_size = 30
	board_label.outline_size = 8
	board_label.modulate = Color(1.0, 0.9, 0.5)
	board_label.position = Vector3(-W / 2 + 0.3, 2.6, -1.2)
	board_label.rotation_degrees.y = 90.0
	board_label.width = 600.0
	board_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(board_label)
	set_contract_text()


func set_contract_text() -> void:
	var c := Contracts.find(Net.contract_id)
	board_label.text = "PROCHAIN CASSE :\n%s %s\n%s" % [c["name"], Contracts.stars_text(c), Contracts.fee_text(c)]


func _build_bench() -> void:
	# L'établi, et l'étagère où l'équipement acheté est exposé.
	_furniture("workbench", -0.5, -D / 2 + 0.55, 0.0, 0.0)
	spots["bench"] = Vector3(-0.5, 0.1, -D / 2 + 1.6)
	_furniture("shelf", -3.6, -D / 2 + 0.4, 0.0, 0.0)
	var slots := {
		"chaussures": Vector3(-4.1, 0.73, -D / 2 + 0.4), "pince": Vector3(-3.1, 0.73, -D / 2 + 0.4),
		"sangles": Vector3(-4.1, 1.29, -D / 2 + 0.4), "camionnette": Vector3(-3.1, 1.29, -D / 2 + 0.4),
		"diable": Vector3(-2.2, 0.0, -D / 2 + 0.45),
		# Sur l'établi.
		"ventouses": Vector3(-1.2, 0.93, -D / 2 + 0.45), "brouilleur": Vector3(0.3, 0.93, -D / 2 + 0.45),
	}
	var models := {"chaussures": "eqShoes", "pince": "eqCutters", "sangles": "eqStraps", "camionnette": "eqKeys", "diable": "eqDolly",
		"ventouses": "eqSuction", "brouilleur": "eqJammer"}
	for id in slots:
		var slot := Node3D.new()
		slot.position = slots[id]
		add_child(slot)
		var model := Props.model("butin_props/" + models[id], 1.0)
		model.name = "Modele"
		slot.add_child(model)
		var tag := Label3D.new()
		tag.name = "Etiquette"
		tag.font_size = 28
		tag.outline_size = 6
		tag.position = Vector3(0, 0.25, 0.3)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		slot.add_child(tag)
		_equipment_slots[id] = slot


## L'étagère montre l'équipement acheté ; à la place des autres, une étiquette de prix.
func refresh_equipment() -> void:
	for id in _equipment_slots:
		var slot: Node3D = _equipment_slots[id]
		var owned := Profil.has(id)
		slot.get_node("Modele").visible = owned
		var tag: Label3D = slot.get_node("Etiquette")
		tag.text = "" if owned else "%d $" % int(Profil.item(id)["price"])
		tag.modulate = Color(1.0, 0.85, 0.3)


func _build_trophies() -> void:
	# Le mur des trophées : la coupe, et les records de la bande.
	_furniture("shelf", -W / 2 + 0.3, 3.0, 90.0, 0.0)
	_furniture("trophy", -W / 2 + 0.3, 3.0, 90.0, 1.32, false)
	spots["trophies"] = Vector3(-W / 2 + 1.3, 0.1, 3.0)
	trophy_label = Label3D.new()
	trophy_label.font_size = 30
	trophy_label.outline_size = 6
	trophy_label.modulate = Color(1.0, 0.95, 0.8)
	trophy_label.position = Vector3(-W / 2 + 0.3, 2.3, 3.0)
	trophy_label.rotation_degrees.y = 90.0
	add_child(trophy_label)


func refresh_trophies() -> void:
	trophy_label.text = "TROPHÉES\nMeilleur coup : %d $\nCasses réussis : %d\nTotal gagné : %d $" % [
		Profil.best_heist, Profil.heists_won, Profil.total_earned]


func _build_lounge() -> void:
	# Le coin détente : un vieux canapé, un tapis, une table basse, un frigo.
	_furniture("rugRectangle", -3.8, 3.4, 0.0, 0.01, false)
	_furniture("loungeSofa", -3.8, 4.35, 180.0, 0.0)
	_furniture("tableCoffee", -3.8, 3.0, 0.0, 0.0)
	_furniture("kitchenFridgeLarge", W / 2 - 0.55, -3.8, -90.0, 0.0)
	_furniture("pottedPlant", W / 2 - 0.5, 4.3, 0.0, 0.0)
	# La penderie : on y choisit sa tenue.
	_furniture("wardrobe", W / 2 - 0.35, 2.4, -90.0, 0.0)
	spots["wardrobe"] = Vector3(W / 2 - 1.5, 0.1, 2.4)
	var tag := Label3D.new()
	tag.text = "PENDERIE"
	tag.font_size = 48
	tag.outline_size = 10
	tag.modulate = Color(1.0, 0.85, 0.3)
	tag.position = Vector3(W / 2 - 0.6, 2.45, 2.4)
	tag.rotation_degrees.y = -90.0
	add_child(tag)
