extends "res://levels/level_base.gd"
## « La bijouterie du centre-ville » (contrat facile).
##
## Plan : la boutique (x de -6 à 6, z de -2 à 8) donne sur la rue au sud.
## - Devant : deux grandes vitrines de devanture (on peut les casser en lançant un objet,
##   mais l'alarme sonne) et l'entrée, fermée par un rideau de fer.
## - Dedans : la salle d'exposition et ses vitrines à bijoux, puis l'arrière-boutique.
## - Le passage discret : la ruelle à l'est mène à la cour, puis à la porte de derrière.
## Un seul gardien de nuit, pas de chien. La camionnette attend dans la rue.

const DisplayCaseScript := preload("res://levels/display_case.gd")

const WALL_H := 3.4
const T := 0.2
const COLOR_WALL_IN := Color(0.86, 0.82, 0.74)
const COLOR_FACADE := Color(0.55, 0.5, 0.58)
const COLOR_FLOOR_SHOP := Color(0.32, 0.24, 0.2)
const COLOR_STREET := Color(0.13, 0.13, 0.16)
const COLOR_SIDEWALK := Color(0.35, 0.35, 0.38)

const MATERIALS := {
	"Bague en diamant": "metal", "Bague en rubis": "metal", "Collier de perles": "metal", "Collier en or": "metal",
	"Montre suisse": "metal", "Montre de plongée": "metal", "Parure d'émeraudes": "metal", "Broche ancienne": "metal",
	"Coffre-fort": "metal", "Horloge de collection": "wood", "Ordinateur portable": "plastic",
}


func _init() -> void:
	surface_patterns = {
		COLOR_WALL_IN: ["wallpaper", 1.0], COLOR_FACADE: ["brick", 1.0], COLOR_FLOOR_SHOP: ["big_tiles", 1.2],
		COLOR_STREET: ["asphalt", 2.0], COLOR_SIDEWALK: ["pavers", 1.0], COLOR_FACADE.darkened(0.25): ["brick", 1.2],
	}
	player_spawn = Vector3(11.0, 0.1, 9.5)
	player_spawn_yaw = deg_to_rad(90.0) # Regarde vers l'ouest, vers la boutique.
	loot_materials = MATERIALS
	guard_routes = [
		# Le gardien de nuit : la salle d'exposition, puis l'arrière-boutique.
		[Vector3(-4.0, 0.1, 5.4), Vector3(4.0, 0.1, 5.4), Vector3(1.5, 0.1, 0.5), Vector3(-4.0, 0.1, 0.0)],
	]


func _ready() -> void:
	seed(5150)
	_build_environment()
	_build_street()
	_build_shop()
	# Dehors, les murs de la boutique sont en briques (dedans, en papier peint).
	_outer_skin(COLOR_WALL_IN, COLOR_FACADE, Rect2(-6.0, -2.0, 12.0, 10.0))
	_build_cases_and_loot()
	_place_alarm(Vector3(2.0, 1.3, -2.0 + T / 2.0 + 0.04), 0.0, Vector3(-5.3, 2.6, 8.0 + T / 2.0 + 0.11))
	_place_getaway(Vector3(11.0, 0.04, 15.0), Vector3(11.0, 1.0, 11.25), Vector3(-14.0, 0.04, 15.5))
	_build_navigation()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.7)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.25)
	env.fog_density = 0.012
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.4
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(moon)


func _build_street() -> void:
	_block(Vector3(80.0, 0.2, 60.0), Vector3(0.0, -0.1, 0.0), COLOR_SIDEWALK).set_meta("surface", "concrete")
	_block(Vector3(80.0, 0.04, 6.0), Vector3(0.0, 0.02, 15.0), COLOR_STREET).set_meta("surface", "concrete")
	for i in 14:
		_block(Vector3(1.6, 0.01, 0.15), Vector3(-32.5 + i * 5.0, 0.045, 15.0), Color(0.85, 0.85, 0.8), 0.9, false)
	# Les immeubles voisins (on ne peut pas y entrer).
	for b in [[Vector3(10.0, 9.0, 17.0), Vector3(-11.0, 4.5, -0.5)], [Vector3(10.0, 9.0, 17.0), Vector3(14.0, 4.5, -0.5)],
			[Vector3(18.0, 6.0, 1.0), Vector3(1.5, 3.0, -9.5)]]:
		_block(b[0], b[1], COLOR_FACADE.darkened(0.25), 0.95)
	# Fenêtres éclairées des voisins, sur leurs façades côté rue.
	for x in [-14.0, -11.0, -8.0, 11.0, 14.0, 17.0]:
		for y in [2.0, 5.0]:
			var lit := _block(Vector3(1.2, 1.2, 0.05), Vector3(x, y, 8.03), Color(1.0, 0.62, 0.28), 0.3, false)
			_glow(lit, Color(1.0, 0.62, 0.28), 0.5)
	# Réverbères.
	for x in [-6.0, 6.0, 16.0]:
		_block(Vector3(0.15, 4.0, 0.15), Vector3(x, 2.0, 11.6), Color(0.15, 0.15, 0.17), 0.6)
		_light(Vector3(x, 3.9, 11.4), 2.0, 12.0, false)


func _build_shop() -> void:
	# Sols : parquet sombre dedans, béton dans la cour et la ruelle.
	_block(Vector3(12.0, 0.05, 10.0), Vector3(0.0, 0.025, 3.0), COLOR_FLOOR_SHOP, 0.6).set_meta("surface", "wood")
	# Murs extérieurs.
	_wall(Vector3(T, WALL_H, 10.0), Vector3(-6.0, 0.0, 3.0))
	_wall(Vector3(T, WALL_H, 10.0), Vector3(6.0, 0.0, 3.0))
	# Mur nord, avec la porte de derrière (x de 3,2 à 4,8).
	_wall(Vector3(9.2, WALL_H, T), Vector3(-1.4, 0.0, -2.0))
	_wall(Vector3(1.2, WALL_H, T), Vector3(5.4, 0.0, -2.0))
	_block(Vector3(1.6, WALL_H - 2.3, T), Vector3(4.0, 2.3 + (WALL_H - 2.3) / 2.0, -2.0), COLOR_WALL_IN)
	# Façade : deux vitrines de devanture (à casser) et l'entrée fermée par un rideau de fer.
	for side in [-1.0, 1.0]:
		var glass: GlassScript = GlassScript.new()
		glass.name = "Devanture_%d" % (0 if side < 0 else 1)
		glass.setup(Vector3(3.3, 2.2, 0.06))
		glass.position = Vector3(side * 3.35, 1.15, 8.0)
		add_child(glass)
		_block(Vector3(0.4, WALL_H, T), Vector3(side * 5.8, WALL_H / 2.0, 8.0), COLOR_FACADE)
	_block(Vector3(12.0, WALL_H - 2.25, T), Vector3(0.0, 2.25 + (WALL_H - 2.25) / 2.0, 8.0), COLOR_FACADE)
	_block(Vector3(12.0, 0.1, T + 0.04), Vector3(0.0, 0.05, 8.0), COLOR_FACADE)
	_block(Vector3(2.9, 2.25, 0.12), Vector3(0.0, 1.125, 8.05), Color(0.5, 0.52, 0.56), 0.5) # Rideau de fer
	for i in 8:
		_block(Vector3(2.85, 0.03, 0.03), Vector3(0.0, 0.2 + i * 0.27, 8.13), Color(0.35, 0.37, 0.4), 0.5, false)
	for side in [-1.0, 1.0]:
		_block(Vector3(0.12, 2.25, T), Vector3(side * 1.5, 1.125, 8.0), COLOR_FACADE)
	# L'enseigne.
	var sign := Label3D.new()
	sign.text = "BIJOUTERIE LUMIÈRE"
	sign.font_size = 120
	sign.modulate = Color(1.0, 0.82, 0.3)
	sign.position = Vector3(0.0, 2.85, 8.13)
	add_child(sign)
	# Cloison entre la salle d'exposition et l'arrière-boutique (porte de 1,6 m).
	_wall(Vector3(5.2, WALL_H, T), Vector3(-3.4, 0.0, 2.5))
	_wall(Vector3(5.2, WALL_H, T), Vector3(3.4, 0.0, 2.5))
	_block(Vector3(1.6, WALL_H - 2.3, T), Vector3(0.0, 2.3 + (WALL_H - 2.3) / 2.0, 2.5), COLOR_WALL_IN)
	_block(Vector3(12.4, 0.2, 10.4), Vector3(0.0, WALL_H + 0.1, 3.0), Color(0.78, 0.74, 0.68))
	# Lumières : chaudes dans la boutique, une veilleuse dans l'arrière-boutique.
	for pos in [Vector3(-3.0, 0, 5.3), Vector3(3.0, 0, 5.3), Vector3(0.0, 0, 0.3)]:
		var lamp := Props.place(self, "butin_props/lampSquareCeiling", Vector3(pos.x, WALL_H - 0.5, pos.z), 0.0, 1.0, false)
		Props.no_shadows(lamp)
		_light(Vector3(pos.x, WALL_H - 0.6, pos.z), 1.4, 7.0, pos.z > 2.0)
	# Arrière-boutique : bureau, étagères, plante.
	_furniture("desk", -4.2, -1.3, 0.0)
	_furniture("chairDesk", -4.2, -0.3, 180.0)
	_furniture("shelf", 5.4, 0.6, -90.0, 0.05)
	_furniture("shelf", -5.55, 1.6, 90.0, 0.05)
	_furniture("pottedPlant", 5.5, 7.4)
	_furniture("rugRectangle", 0.0, 5.3, 90.0, 0.055, false)
	# Le comptoir, contre le rideau de fer (sans boucher la porte de l'arrière-boutique).
	_furniture("counter", 0.0, 7.25, 0.0)
	_furniture("cashRegister", -0.6, 7.25, 0.0, 1.05, false)


func _wall(size: Vector3, base: Vector3) -> void:
	_block(size, base + Vector3(0.0, size.y / 2.0, 0.0), COLOR_WALL_IN)


func _build_cases_and_loot() -> void:
	# Les vitrines à bijoux, chacune avec deux bijoux sous la vitre.
	var cases := [
		[Vector3(-3.4, 0.05, 4.3), "Bague en diamant", 900, "ring", "Collier de perles", 1200, "necklace"],
		[Vector3(3.4, 0.05, 4.3), "Montre suisse", 800, "watch", "Bague en rubis", 700, "ring"],
		[Vector3(-3.4, 0.05, 6.6), "Parure d'émeraudes", 1500, "jewels", "Broche ancienne", 500, "ring"],
		[Vector3(3.4, 0.05, 6.6), "Collier en or", 900, "necklace", "Montre de plongée", 600, "watch"],
	]
	var sizes := {"ring": Vector3(0.1, 0.08, 0.1), "necklace": Vector3(0.3, 0.08, 0.24), "watch": Vector3(0.15, 0.08, 0.15),
		"jewels": Vector3(0.25, 0.14, 0.18)}
	for i in cases.size():
		var c: Array = cases[i]
		var case_node: Node3D = DisplayCaseScript.new()
		case_node.name = "Vitrine_%d" % i
		case_node.position = c[0]
		add_child(case_node)
		for k in 2:
			var item_name: String = c[1 + k * 3]
			var model: String = c[3 + k * 3]
			var size: Vector3 = sizes[model]
			var pos: Vector3 = case_node.shelf_point(-0.3 if k == 0 else 0.3) + Vector3(0.0, size.y / 2.0, 0.0)
			_loot(item_name, c[2 + k * 3], 0.3, size, 0.5, Color(1.0, 0.85, 0.3), pos, randf() * 40.0 - 20.0, model)
	# Sur le comptoir : la recette du jour.
	for x in [0.3, 0.6]:
		_loot("Liasse de billets", 250, 0.2, Vector3(0.16, 0.05, 0.08), 0.0, Color(0.45, 0.72, 0.42), Vector3(x, 1.1, 7.25), randf() * 90.0, "cash")
	# L'horloge de collection, dans un coin : lourde et fragile.
	_loot("Horloge de collection", 1500, 40.0, Vector3(0.55, 2.0, 0.4), 1.5, Color(0.36, 0.19, 0.09), Vector3(-5.4, 1.06, 7.4), 180.0, "grandfatherClock")
	# L'arrière-boutique : le petit coffre-fort et l'ordinateur du bijoutier.
	_loot("Coffre-fort", 2500, 60.0, Vector3(0.65, 0.65, 0.65), 0.0, Color(0.3, 0.32, 0.35), Vector3(-1.5, 0.4, -1.35), 0.0, "safe")
	_loot("Ordinateur portable", 500, 2.0, Vector3(0.5, 0.3, 0.45), 1.2, Color(0.5, 0.5, 0.55), Vector3(-4.2, 1.05, -1.4), 0.0, "laptop")
	_loot("Liasse de billets", 250, 0.2, Vector3(0.16, 0.05, 0.08), 0.0, Color(0.45, 0.72, 0.42), Vector3(-3.7, 0.92, -1.2), 30.0, "cash")
