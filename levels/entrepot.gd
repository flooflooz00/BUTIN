extends "res://levels/level_base.gd"
## « L'entrepôt du port » (contrat très difficile, entrée payante).
##
## Plan (le nord est vers -Z) :
## - au nord, le quai et la mer (on ne peut pas tomber à l'eau : un garde-corps invisible) ;
## - à l'ouest, l'entrepôt (x de -20 à -4, z de -8 à 8) : rayonnages, palettes, et le bureau
##   (coin sud-ouest) avec le coffre, l'alarme et la console des caméras ;
## - à l'est, le parc à conteneurs sous la grue portique ; le conteneur de montres est
##   tout en haut d'une pile : il faut la grue pour le descendre ;
## - au sud, la clôture et son grand portail, la rue et la camionnette.
## Le chariot élévateur attend devant la grande porte de l'entrepôt.

const CameraScript := preload("res://levels/security_camera.gd")
const ConsoleScript := preload("res://levels/security_console.gd")
const ForkliftScript := preload("res://levels/forklift.gd")
const CraneScript := preload("res://levels/crane.gd")
const ContainerScript := preload("res://levels/watch_container.gd")

const WALL_H := 6.0
const T := 0.3
const COLOR_GROUND := Color(0.36, 0.36, 0.38)
const COLOR_STREET := Color(0.13, 0.13, 0.16)
const COLOR_WAREHOUSE := Color(0.55, 0.6, 0.66)
const COLOR_OFFICE := Color(0.82, 0.8, 0.74)
const COLOR_CARPET := Color(0.35, 0.3, 0.45)
const COLOR_QUAY := Color(0.5, 0.48, 0.45)
const COLOR_FENCE := Color(0.3, 0.32, 0.34)
const COLOR_WATER := Color(0.04, 0.12, 0.22)

const MATERIALS := {
	"Palette de téléphones": "soft", "Moteur de bateau": "metal", "Caisse de grands crus": "glass",
	"Carton de consoles": "plastic", "Coffre-fort": "metal", "Ordinateur portable": "plastic",
	"Liasse de billets": "soft", "Montre de luxe": "metal", "Coffret de montres": "wood", "Bouteille de nitro": "glass",
}

var forklift: CharacterBody3D
var crane: Node3D
var watch_container: RigidBody3D


func _init() -> void:
	player_spawn = Vector3(-3.5, 0.1, 18.5)
	player_spawn_yaw = 0.0
	loot_materials = MATERIALS
	surface_patterns = {
		COLOR_GROUND: ["concrete", 3.0], COLOR_STREET: ["asphalt", 2.0], COLOR_WAREHOUSE: ["metal", 0.8],
		COLOR_OFFICE: ["plaster", 2.0], COLOR_CARPET: ["carpet", 1.0], COLOR_QUAY: ["stone", 1.5],
		COLOR_FENCE: ["metal", 0.5],
	}
	guard_routes = [
		# L'entrepôt.
		[Vector3(-6.0, 0.1, -5.0), Vector3(-18.0, 0.1, 0.5), Vector3(-8.0, 0.1, 5.5)],
		# Le tour du parc à conteneurs, le long du quai.
		[Vector3(1.0, 0.1, -12.8), Vector3(22.5, 0.1, -12.8), Vector3(22.5, 0.1, 4.0), Vector3(1.0, 0.1, 4.0)],
		# Le portail.
		[Vector3(-3.0, 0.1, 12.0), Vector3(20.0, 0.1, 12.0)],
		# Le bureau et l'entrée de l'entrepôt.
		[Vector3(-17.5, 0.1, 6.0), Vector3(-12.0, 0.1, 4.5), Vector3(-2.0, 0.1, 6.0)],
	]
	dog_roam_points = [Vector3(1.5, 0.1, 3.5), Vector3(11.5, 0.1, 4.0), Vector3(21.8, 0.1, -3.0),
		Vector3(11.5, 0.1, -12.8), Vector3(1.5, 0.1, -12.8)]


func _ready() -> void:
	seed(4242)
	_build_environment()
	_build_ground()
	_build_warehouse()
	_build_yard()
	_build_security()
	_build_loot()
	# Le boîtier d'alarme dans le bureau, la sirène sur la façade sud de l'entrepôt.
	_place_alarm(Vector3(-15.0 - T / 2.0, 1.3, 6.2), -90.0, Vector3(-12.0, 4.5, 8.0 + T / 2.0 + 0.11))
	_place_getaway(Vector3(3.0, 0.04, 19.5), Vector3(3.0, 1.0, 15.75), Vector3(16.0, 0.04, 20.0))
	_build_navigation()
	_build_machines()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.06, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.7)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.13, 0.25)
	env.fog_density = 0.012
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.45
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	add_child(moon)


func _wall(size: Vector3, base: Vector3, color := COLOR_WAREHOUSE) -> void:
	_block(size, base + Vector3(0.0, size.y / 2.0, 0.0), color)


## Un mur invisible (pour ne pas tomber à l'eau).
func _invisible(size: Vector3, pos: Vector3) -> void:
	_block(size, pos, Color.BLACK).get_child(0).visible = false


func _build_ground() -> void:
	_block(Vector3(90.0, 0.2, 50.0), Vector3(0.0, -0.1, 11.0), COLOR_GROUND).set_meta("surface", "concrete")
	_block(Vector3(90.0, 0.04, 6.0), Vector3(0.0, 0.02, 19.5), COLOR_STREET).set_meta("surface", "concrete")
	for i in 16:
		_block(Vector3(1.6, 0.01, 0.15), Vector3(-37.5 + i * 5.0, 0.045, 19.5), Color(0.85, 0.85, 0.8), 0.9, false)
	# Le quai, la mer, et les bittes d'amarrage.
	_block(Vector3(90.0, 1.8, 0.5), Vector3(0.0, -0.9, -14.25), COLOR_QUAY)
	_block(Vector3(90.0, 0.02, 0.25), Vector3(0.0, 0.01, -13.8), Color(1.0, 0.72, 0.0), 0.8, false)
	var water := _block(Vector3(90.0, 0.2, 40.0), Vector3(0.0, -1.7, -34.5), COLOR_WATER, 0.05, false)
	_glow(water, Color(0.03, 0.08, 0.16), 0.3)
	_invisible(Vector3(90.0, 2.0, 0.2), Vector3(0.0, 1.0, -14.1))
	for x in [-20.0, -12.0, -4.0, 4.0, 12.0, 20.0]:
		Props.place(self, "butin_props/bollard", Vector3(x, 0.0, -13.4), 0.0, 1.0)
	# La clôture : à l'ouest, à l'est et au sud (avec le grand portail, de x = -4 à 4).
	_fence(Vector3(-24.0, 0.0, -14.0), Vector3(-24.0, 0.0, 14.0))
	_fence(Vector3(26.0, 0.0, -14.0), Vector3(26.0, 0.0, 14.0))
	_fence(Vector3(-24.0, 0.0, 14.0), Vector3(-4.0, 0.0, 14.0))
	_fence(Vector3(4.0, 0.0, 14.0), Vector3(26.0, 0.0, 14.0))
	for x in [-4.2, 4.2]:
		_block(Vector3(0.4, 3.0, 0.4), Vector3(x, 1.5, 14.0), Color(1.0, 0.72, 0.0), 0.6)
	var sign := Label3D.new()
	sign.text = "PORT AUTONOME — TERMINAL 4"
	sign.font_size = 90
	sign.outline_size = 14
	sign.modulate = Color(1.0, 0.9, 0.7)
	sign.position = Vector3(0.0, 3.4, 14.05) # Lisible depuis la rue (au sud).
	add_child(sign)
	# Les grands projecteurs du terminal.
	for pos in [Vector3(-2.0, 0.0, -12.5), Vector3(24.5, 0.0, -12.5), Vector3(24.5, 0.0, 12.5), Vector3(-22.5, 0.0, 12.5)]:
		_block(Vector3(0.25, 9.0, 0.25), pos + Vector3(0.0, 4.5, 0.0), COLOR_FENCE, 0.6)
		var spot := SpotLight3D.new()
		spot.position = pos + Vector3(0.0, 8.8, 0.0)
		spot.look_at_from_position(spot.position, Vector3(10.0, 0.0, -3.0) if pos.x > -10.0 else Vector3(-8.0, 0.0, 6.0))
		spot.light_color = Color(1.0, 0.86, 0.62)
		spot.light_energy = 5.0
		spot.spot_range = 30.0
		spot.spot_angle = 35.0
		spot.shadow_enabled = true
		add_child(spot)


## Une clôture grillagée entre deux points : poteaux, panneaux, et barbelés en haut.
func _fence(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var middle := (from + to) / 2.0
	var along_x := absf(to.x - from.x) > absf(to.z - from.z)
	var size := Vector3(length, 2.4, 0.06) if along_x else Vector3(0.06, 2.4, length)
	_block(size, middle + Vector3(0.0, 1.2, 0.0), COLOR_FENCE, 0.6)
	var posts := int(length / 3.0)
	for i in posts + 1:
		var p := from.lerp(to, float(i) / posts)
		_block(Vector3(0.12, 2.7, 0.12), p + Vector3(0.0, 1.35, 0.0), Color(0.2, 0.2, 0.22), 0.6, false)


func _build_warehouse() -> void:
	# Murs : la grande porte à l'est (z de -2,5 à 2,5) et une petite porte au sud (x de -10 à -8,6).
	_wall(Vector3(16.0, WALL_H, T), Vector3(-12.0, 0.0, -8.0))
	_wall(Vector3(T, WALL_H, 16.0), Vector3(-20.0, 0.0, 0.0))
	_wall(Vector3(T, WALL_H, 5.5), Vector3(-4.0, 0.0, -5.25))
	_wall(Vector3(T, WALL_H, 5.5), Vector3(-4.0, 0.0, 5.25))
	_block(Vector3(T, WALL_H - 4.5, 5.0), Vector3(-4.0, 4.5 + (WALL_H - 4.5) / 2.0, 0.0), COLOR_WAREHOUSE)
	_wall(Vector3(10.0, WALL_H, T), Vector3(-15.0, 0.0, 8.0))
	_wall(Vector3(4.6, WALL_H, T), Vector3(-6.3, 0.0, 8.0))
	_block(Vector3(1.4, WALL_H - 2.3, T), Vector3(-9.3, 2.3 + (WALL_H - 2.3) / 2.0, 8.0), COLOR_WAREHOUSE)
	_block(Vector3(16.6, 0.3, 16.6), Vector3(-12.0, WALL_H + 0.15, 0.0), Color(0.3, 0.32, 0.35))
	# Bandes jaunes et noires autour de la grande porte, et marquage au sol.
	for z in [-2.6, 2.6]:
		_block(Vector3(0.05, 4.5, 0.25), Vector3(-3.83, 2.25, z), Color(1.0, 0.72, 0.0), 0.8, false)
	for x in [-11.0, -5.0]:
		_block(Vector3(0.12, 0.01, 14.0), Vector3(x, 0.006, 0.5), Color(1.0, 0.72, 0.0), 0.8, false)
	var name_sign := Label3D.new()
	name_sign.text = "ENTREPÔT 4"
	name_sign.font_size = 160
	name_sign.outline_size = 18
	name_sign.modulate = Color(1.0, 0.85, 0.3)
	name_sign.position = Vector3(-3.8, 5.2, 0.0)
	name_sign.rotation_degrees.y = 90.0
	add_child(name_sign)
	# Lumières suspendues.
	for x in [-17.0, -11.0, -6.5]:
		for z in [-4.0, 3.0]:
			var lamp := Props.place(self, "butin_props/lampSquareCeiling", Vector3(x, WALL_H - 0.6, z), 0.0, 1.0, false)
			Props.no_shadows(lamp)
			_light(Vector3(x, WALL_H - 0.7, z), 1.4, 10.0, x == -11.0)
	# Le bureau (coin sud-ouest) : moquette, cloisons, porte au nord.
	_block(Vector3(5.0, 0.03, 5.0), Vector3(-17.5, 0.015, 5.5), COLOR_CARPET, 0.95, false)
	# (Une porte de 1,8 m : assez large pour que les gardes passent.)
	_wall(Vector3(2.6, 3.0, 0.15), Vector3(-18.7, 0.0, 3.0), COLOR_OFFICE)
	_wall(Vector3(0.6, 3.0, 0.15), Vector3(-15.3, 0.0, 3.0), COLOR_OFFICE)
	_block(Vector3(1.8, 0.7, 0.15), Vector3(-16.5, 2.65, 3.0), COLOR_OFFICE)
	_wall(Vector3(0.15, 3.0, 5.0), Vector3(-15.0, 0.0, 5.5), COLOR_OFFICE)
	_block(Vector3(5.0, 0.12, 5.0), Vector3(-17.5, 3.06, 5.5), COLOR_OFFICE)
	_light(Vector3(-17.5, 2.7, 5.5), 1.2, 6.0, true)
	_furniture("desk", -17.6, 7.4, 180.0)
	_furniture("chairDesk", -17.6, 6.6, 0.0)
	_furniture("bookcaseOpen", -19.6, 4.4, 90.0)
	_furniture("pottedPlant", -15.5, 7.5)
	# Les rayonnages : le long du mur nord, et une rangée au milieu.
	for x in [-18.5, -15.6, -12.7, -9.8]:
		_rack(x, -7.2)
	for x in [-18.5, -15.6, -12.7]:
		_rack(x, -2.0)
	# Du décor sur les étagères et au sol : caisses, cartons, palettes vides.
	for spot in [[-18.5, 1.48, -7.2, "woodCrate"], [-12.7, 2.68, -7.2, "cardboardBox"], [-9.8, 1.48, -7.2, "woodCrate"],
			[-15.6, 0.28, -2.0, "woodCrate"], [-18.5, 2.68, -2.0, "cardboardBox"], [-12.7, 1.48, -2.0, "cardboardBox"]]:
		Props.place(self, "butin_props/" + spot[3], Vector3(spot[0], spot[1], spot[2]), randf() * 20.0 - 10.0, 0.8 if spot[3] == "woodCrate" else 1.0, false)
	for spot in [Vector3(-7.0, 0.0, -6.5), Vector3(-7.0, 0.15, -6.5), Vector3(-19.0, 0.0, 1.5)]:
		Props.place(self, "butin_props/pallet", spot, 90.0, 1.0)
	Props.place(self, "butin_props/woodCrate", Vector3(-6.5, 0.0, 6.5), 10.0, 1.0)
	Props.place(self, "butin_props/woodCrate", Vector3(-7.6, 0.0, 6.7), -5.0, 1.0)


## Un rayonnage : le modèle, et une collision par montant et par plateau (une seule boîte
## pour tout le meuble enfermerait ce qui est posé sur les étagères).
func _rack(x: float, z: float) -> void:
	_furniture("palletRack", x, z, 0.0, 0.05, false)
	var w := 2.7
	var d := 1.1
	var body := StaticBody3D.new()
	body.position = Vector3(x, 0.05, z)
	add_child(body)
	var parts := []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			parts.append([Vector3(0.08, 3.0, 0.08), Vector3(sx * (w / 2.0 - 0.04), 1.5, sz * (d / 2.0 - 0.04))])
	for shelf_z in [0.15, 1.35, 2.55]:
		parts.append([Vector3(w, 0.1, d), Vector3(0.0, shelf_z + 0.025, 0.0)])
	for part in parts:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = part[0]
		col.shape = shape
		col.position = part[1]
		body.add_child(col)


func _build_yard() -> void:
	# Les piles de conteneurs : [x, z, couleurs de bas en haut].
	var stacks := [
		[4.0, -8.5, ["containerBlue", "containerRed"]], [4.0, -1.0, ["containerGreen"]],
		[9.0, -8.5, ["containerYellow"]], [9.0, -1.0, ["containerRed", "containerBlue"]],
		[14.0, -8.5, ["containerGreen", "containerYellow"]], [14.0, -1.0, ["containerBlue"]],
		[19.0, -8.5, ["containerRed"]], [19.0, -1.0, ["containerYellow", "containerGreen"]],
	]
	for s in stacks:
		for level in (s[2] as Array).size():
			Props.place(self, "butin_props/" + s[2][level], Vector3(s[0], level * 2.59, s[1]), 0.0, 1.0)
	# Le conteneur de montres, tout en haut de la pile du milieu (x = 14, z = -1).
	watch_container = ContainerScript.new()
	watch_container.name = "ConteneurMontres"
	watch_container.position = Vector3(14.0, 2.59 + 2.59 / 2.0 + 0.02, -1.0)
	add_child(watch_container)
	# Des palettes et des caisses qui traînent dans le parc.
	Props.place(self, "butin_props/pallet", Vector3(1.5, 0.0, 9.5), 30.0, 1.0)
	Props.place(self, "butin_props/woodCrate", Vector3(23.0, 0.0, 8.0), 15.0, 1.0)
	Props.place(self, "butin_props/woodCrate", Vector3(22.6, 1.0, 8.2), -10.0, 0.8, false)


func _build_security() -> void:
	var console: Node3D = ConsoleScript.new()
	console.name = "Console"
	console.position = Vector3(-19.4, 0.05, 6.0)
	console.rotation_degrees.y = 90.0
	add_child(console)
	# Les caméras : position, direction de base (degrés), amplitude, décalage.
	var cameras := [
		[Vector3(-4.6, 5.0, -7.6), 45.0, 40.0, 0.0],   # Dans l'entrepôt, coin nord-est
		[Vector3(-3.7, 5.0, -7.0), -45.0, 45.0, 1.5],  # Façade est : le parc à conteneurs
		[Vector3(2.0, 3.8, 13.6), 180.0, 50.0, 3.0],   # Sur le portail, vers le parc
	]
	for i in cameras.size():
		var c: Array = cameras[i]
		var cam: Node3D = CameraScript.new()
		cam.name = "Camera_%d" % i
		cam.position = c[0]
		cam.setup(c[1] + 180.0, c[2], c[3])
		add_child(cam)


func _build_loot() -> void:
	# Dans l'entrepôt.
	for z in [-4.6, 4.6]:
		_loot("Palette de téléphones", 6000, 300.0, Vector3(1.2, 1.3, 1.0), 0.6, Color(0.72, 0.55, 0.35), Vector3(-7.5, 0.7, z), 90.0, "phonePallet")
	_loot("Moteur de bateau", 2500, 90.0, Vector3(0.5, 1.3, 0.7), 0.4, Color(0.92, 0.92, 0.9), Vector3(-12.5, 0.7, 1.2), 30.0, "boatMotor")
	_loot("Caisse de grands crus", 1800, 25.0, Vector3(0.6, 0.35, 0.4), 2.0, Color(0.85, 0.7, 0.45), Vector3(-15.6, 1.67, -7.2), 0.0, "wineCrate")
	_loot("Caisse de grands crus", 1800, 25.0, Vector3(0.6, 0.35, 0.4), 2.0, Color(0.85, 0.7, 0.45), Vector3(-15.6, 0.47, -7.2), 0.0, "wineCrate")
	for spot in [Vector3(-18.5, 0.52, -7.2), Vector3(-12.7, 1.72, -7.2), Vector3(-9.8, 0.52, -7.2)]:
		_loot("Carton de consoles", 900, 15.0, Vector3(0.6, 0.45, 0.5), 0.8, Color(0.72, 0.55, 0.35), spot, randf() * 20.0, "electronicsBox")
	# Dans le bureau.
	_loot("Coffre-fort", 5000, 120.0, Vector3(0.8, 0.8, 0.8), 0.0, Color(0.3, 0.32, 0.35), Vector3(-19.3, 0.45, 7.4), 90.0, "safe")
	_loot("Ordinateur portable", 500, 2.0, Vector3(0.5, 0.3, 0.45), 1.2, Color(0.5, 0.5, 0.55), Vector3(-17.6, 1.0, 7.5), 180.0, "laptop")
	for spot in [Vector3(-17.0, 0.95, 7.3), Vector3(-18.5, 1.5, -2.0), Vector3(22.6, 1.85, 8.2)]:
		_loot("Liasse de billets", 250, 0.2, Vector3(0.16, 0.05, 0.08), 0.0, Color(0.45, 0.72, 0.42), spot, randf() * 90.0, "cash")
	# Dans le conteneur de montres : huit montres de luxe et le coffret.
	var items := loot_items()
	for i in 8:
		_loot("Montre de luxe", 900, 0.3, Vector3(0.15, 0.08, 0.15), 0.8, Color(0.95, 0.75, 0.1), Vector3(0.0, -20.0, 0.0), 0.0, "watch")
	_loot("Coffret de montres", 6000, 6.0, Vector3(0.5, 0.25, 0.35), 0.6, Color(0.1, 0.1, 0.1), Vector3(0.0, -20.0, 0.0), 0.0, "watchBox")
	var new_items := loot_items().filter(func(item: Node) -> bool: return not items.has(item))
	var floor_y := -2.59 / 2.0 + 0.1
	for i in new_items.size():
		var item: RigidBody3D = new_items[i]
		var offset := Vector3(-0.6 + (i % 3) * 0.6, floor_y + 0.05, -2.2 + (i / 3) * 0.8)
		if item.get("item_name") == "Coffret de montres":
			offset = Vector3(0.0, floor_y + 0.13, 1.4)
		watch_container.add_content(item, offset)
	# La nitroglycérine, tout en haut d'un rayonnage : la faire tomber, c'est BOUM.
	_loot("Bouteille de nitro", 4000, 2.5, Vector3(0.25, 0.45, 0.25), 3.0, Color(0.35, 0.95, 0.25), Vector3(-9.8, 2.93, -7.2), 0.0, "nitroBottle", "nitro")


func _build_machines() -> void:
	# Le chariot élévateur, devant la grande porte de l'entrepôt (tourné vers elle).
	forklift = ForkliftScript.new()
	forklift.name = "Chariot"
	forklift.position = Vector3(0.5, 0.05, 5.5)
	forklift.rotation_degrees.y = 90.0
	add_child(forklift)
	# La grue portique au-dessus du parc ; son pupitre près du portail.
	crane = CraneScript.new()
	crane.name = "Grue"
	crane.setup(Rect2(2.0, -11.0, 19.0, 17.0), Vector3(-1.0, 0.0, 9.5))
	add_child(crane)
