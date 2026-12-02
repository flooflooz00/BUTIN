extends "res://levels/level_base.gd"
## « Le musée municipal » (contrat difficile, entrée payante).
##
## Plan (x de -12 à 12, z de -10 à 10), entrée principale au sud (fermée) :
## - au nord, trois galeries en enfilade (G1 à l'ouest, G2 au centre, G3 à l'est),
##   reliées par des passages gardés par des lasers ;
## - au sud, le hall (au centre), la réserve et son quai de chargement (à l'ouest :
##   l'entrée discrète), la salle de sécurité (à l'est : alarme et console des caméras).
## Des caméras balaient les salles. Quatre gardes. La statue de 300 kg trône dans G2.

const CameraScript := preload("res://levels/security_camera.gd")
const LaserScript := preload("res://levels/laser.gd")
const ConsoleScript := preload("res://levels/security_console.gd")
const DisplayCaseScript := preload("res://levels/display_case.gd")

const WALL_H := 4.0
const T := 0.25
const COLOR_WALL_IN := Color(0.88, 0.85, 0.80)
const COLOR_GALLERY := Color(0.55, 0.12, 0.14) # Les murs rouges des galeries
const COLOR_STONE := Color(0.62, 0.6, 0.58)
const COLOR_FLOOR := Color(0.5, 0.42, 0.34)
const COLOR_PLAZA := Color(0.4, 0.4, 0.43)

const MATERIALS := {
	"Statue de l'Empereur": "metal", "Couronne royale": "metal", "Masque doré": "metal", "Œuf de dinosaure": "soft",
	"Vase antique": "glass", "Grand tableau": "wood", "Portrait de la comtesse": "wood", "Paysage marin": "wood",
	"Nature morte": "wood",
}


func _init() -> void:
	surface_patterns = {
		COLOR_WALL_IN: ["plaster", 2.0], COLOR_GALLERY: ["wallpaper", 1.2], COLOR_STONE: ["stone", 2.0],
		COLOR_FLOOR: ["planks", 1.4], COLOR_PLAZA: ["pavers", 1.5],
	}
	player_spawn = Vector3(-16.0, 0.1, 16.0)
	player_spawn_yaw = deg_to_rad(20.0)
	loot_materials = MATERIALS
	guard_routes = [
		# Le hall et la galerie centrale.
		[Vector3(-3.0, 0.1, 5.0), Vector3(3.0, 0.1, 5.0), Vector3(0.0, 0.1, -4.0)],
		# Les trois galeries, d'ouest en est.
		# (Les points évitent les socles : un garde qui s'y cogne ferait tomber l'œuf.)
		[Vector3(-8.0, 0.1, -2.5), Vector3(0.0, 0.1, -7.8), Vector3(8.0, 0.1, -2.5)],
		# La salle de sécurité.
		[Vector3(8.0, 0.1, 6.5), Vector3(10.5, 0.1, 3.5)],
		# Dehors : le tour du bâtiment.
		[Vector3(-15.0, 0.1, 13.0), Vector3(15.0, 0.1, 13.0), Vector3(15.0, 0.1, -13.0), Vector3(-15.0, 0.1, -13.0)],
	]


func _ready() -> void:
	seed(1793)
	_build_environment()
	_build_ground()
	_build_building()
	_build_security()
	_build_collection()
	# Le boîtier d'alarme dans la salle de sécurité, la sirène sur la façade.
	_place_alarm(Vector3(11.85 - T / 2.0, 1.3, 5.5), -90.0, Vector3(6.5, 3.0, 10.0 + T / 2.0 + 0.11))
	_place_getaway(Vector3(-16.0, 0.04, 22.0), Vector3(-16.0, 1.0, 18.25), Vector3(14.0, 0.04, 22.5))
	_build_navigation()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.7)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.25)
	env.fog_density = 0.01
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


func _build_ground() -> void:
	_block(Vector3(80.0, 0.2, 80.0), Vector3(0.0, -0.1, 0.0), COLOR_PLAZA).set_meta("surface", "concrete")
	_block(Vector3(80.0, 0.04, 6.0), Vector3(0.0, 0.02, 22.0), Color(0.13, 0.13, 0.16)).set_meta("surface", "concrete")
	for i in 14:
		_block(Vector3(1.6, 0.01, 0.15), Vector3(-32.5 + i * 5.0, 0.045, 22.0), Color(0.85, 0.85, 0.8), 0.9, false)
	# Le parvis : des marches devant l'entrée principale (fermée), des réverbères.
	for i in 3:
		_block(Vector3(8.0 - i * 0.6, 0.15, 1.0), Vector3(0.0, 0.075 + i * 0.15, 10.9 - i * 0.6), COLOR_STONE, 0.9)
	for x in [-14.0, -6.0, 6.0, 14.0]:
		_block(Vector3(0.15, 4.0, 0.15), Vector3(x, 2.0, 18.6), Color(0.15, 0.15, 0.17), 0.6)
		_light(Vector3(x, 3.9, 18.4), 2.0, 12.0, false)


func _wall(size: Vector3, base: Vector3, color := COLOR_WALL_IN) -> void:
	_block(size, base + Vector3(0.0, size.y / 2.0, 0.0), color)


func _build_building() -> void:
	_block(Vector3(24.0, 0.05, 20.0), Vector3(0.0, 0.025, 0.0), COLOR_FLOOR, 0.5).set_meta("surface", "wood")
	_block(Vector3(24.5, 0.3, 20.5), Vector3(0.0, WALL_H + 0.15, 0.0), Color(0.8, 0.78, 0.74))
	# Murs extérieurs (pierre). Ouest : le quai de chargement (z de 4 à 8, grand ouvert).
	_wall(Vector3(24.0, WALL_H, T), Vector3(0.0, 0.0, -10.0), COLOR_STONE)
	_wall(Vector3(T, WALL_H, 14.0), Vector3(-12.0, 0.0, -3.0), COLOR_STONE)
	_wall(Vector3(T, WALL_H, 2.0), Vector3(-12.0, 0.0, 9.0), COLOR_STONE)
	_block(Vector3(T, WALL_H - 3.0, 4.0), Vector3(-12.0, 3.0 + (WALL_H - 3.0) / 2.0, 6.0), COLOR_STONE)
	# Est : la porte du personnel (z de 7 à 8,6), vers la salle de sécurité.
	_wall(Vector3(T, WALL_H, 17.0), Vector3(12.0, 0.0, -1.5), COLOR_STONE)
	_wall(Vector3(T, WALL_H, 1.4), Vector3(12.0, 0.0, 9.3), COLOR_STONE)
	_block(Vector3(T, WALL_H - 2.3, 1.6), Vector3(12.0, 2.3 + (WALL_H - 2.3) / 2.0, 7.8), COLOR_STONE)
	# Sud : la façade, avec la grande porte d'entrée (fermée la nuit).
	_wall(Vector3(24.0, WALL_H, T), Vector3(0.0, 0.0, 10.0), COLOR_STONE)
	_block(Vector3(3.0, 3.2, 0.15), Vector3(0.0, 1.6, 10.15), Color(0.32, 0.2, 0.12), 0.6) # La porte
	var sign := Label3D.new()
	sign.text = "MUSÉE MUNICIPAL"
	sign.font_size = 150
	sign.modulate = Color(1.0, 0.9, 0.7)
	sign.position = Vector3(0.0, 3.6, 10.2)
	add_child(sign)
	# Colonnes de la façade.
	for x in [-6.0, -3.0, 3.0, 6.0]:
		_block(Vector3(0.5, WALL_H, 0.5), Vector3(x, WALL_H / 2.0, 10.4), Color(0.85, 0.83, 0.78), 0.7)

	# Cloison entre les galeries (nord) et le sud du bâtiment (z = 2), avec deux portes :
	# hall -> G2 (x de -1 à 1) et réserve -> G1 (x de -10 à -8,4).
	_wall(Vector3(1.6, WALL_H, T), Vector3(-11.2, 0.0, 2.0))
	_wall(Vector3(7.4, WALL_H, T), Vector3(-4.7, 0.0, 2.0))
	_wall(Vector3(11.0, WALL_H, T), Vector3(6.5, 0.0, 2.0))
	# Cloisons entre les galeries (x = -4 et x = 4), avec un passage de 2 m (z de -5 à -3).
	for x in [-4.0, 4.0]:
		_wall(Vector3(T, WALL_H, 5.0), Vector3(x, 0.0, -7.5), COLOR_GALLERY)
		_wall(Vector3(T, WALL_H, 5.0), Vector3(x, 0.0, -0.5), COLOR_GALLERY)
	# Les murs des galeries, peints en rouge (côté intérieur).
	_block(Vector3(23.4, WALL_H - 0.6, 0.05), Vector3(0.0, (WALL_H - 0.6) / 2.0 + 0.3, -9.85), COLOR_GALLERY, 0.9, false)
	# Cloisons du sud : réserve (x de -12 à -6), hall (x de -6 à 6), salle de sécurité (x de 6 à 12).
	_wall(Vector3(T, WALL_H, 3.0), Vector3(-6.0, 0.0, 3.5))
	_wall(Vector3(T, WALL_H, 3.0), Vector3(-6.0, 0.0, 8.5))
	_wall(Vector3(T, WALL_H, 2.0), Vector3(6.0, 0.0, 3.0))
	_wall(Vector3(T, WALL_H, 4.4), Vector3(6.0, 0.0, 7.8))
	# Lumières : des spots chauds sur les œuvres, une veilleuse dans le hall.
	for pos in [Vector3(-8.0, 0, -5.0), Vector3(0.0, 0, -5.0), Vector3(8.0, 0, -5.0), Vector3(0.0, 0, 6.0),
			Vector3(-9.0, 0, 6.0), Vector3(9.0, 0, 6.0)]:
		var lamp := Props.place(self, "butin_props/lampSquareCeiling", Vector3(pos.x, WALL_H - 0.5, pos.z), 0.0, 1.0, false)
		Props.no_shadows(lamp)
		_light(Vector3(pos.x, WALL_H - 0.6, pos.z), 1.3, 8.0, pos.z < 0.0)
	# Mobilier : bancs, plantes, étagères de la réserve, poteaux de cordon.
	_furniture("museumBench", 0.0, -1.0, 0.0)
	_furniture("museumBench", -8.0, -1.0, 0.0)
	_furniture("museumBench", 8.0, -1.0, 0.0)
	_furniture("pottedPlant", -5.4, 9.4)
	_furniture("pottedPlant", 5.4, 9.4)
	_furniture("shelf", -11.6, 0.0, 90.0)
	_furniture("shelf", -7.0, 9.6, 180.0)
	for x in [-1.2, 1.2]:
		for z in [-6.2, -3.8]:
			_furniture("ropePost", x, z, 0.0, 0.05, false)


func _build_security() -> void:
	# La console de la salle de sécurité (couper caméras et lasers).
	var console: Node3D = ConsoleScript.new()
	console.name = "Console"
	console.position = Vector3(9.0, 0.05, 9.4)
	console.rotation_degrees.y = 0.0
	add_child(console)
	# Les caméras : position, direction de base (degrés), amplitude, décalage.
	var cameras := [
		[Vector3(-5.6, 3.3, 9.6), 135.0, 40.0, 0.0],   # Hall, coin sud-ouest
		[Vector3(-11.6, 3.3, -9.6), -45.0, 40.0, 1.0], # G1
		[Vector3(0.0, 3.3, -9.6), 0.0, 55.0, 2.0],     # G2
		[Vector3(11.6, 3.3, -9.6), 45.0, 40.0, 3.0],   # G3
	]
	for i in cameras.size():
		var c: Array = cameras[i]
		var cam: Node3D = CameraScript.new()
		cam.name = "Camera_%d" % i
		cam.position = c[0]
		cam.setup(c[1] + 180.0, c[2], c[3])
		add_child(cam)
	# Les lasers dans les passages : bas (sauter), mi-hauteur (s'accroupir), clignotants.
	var lasers := [
		# (Un seul laser par passage : bas ET mi-hauteur au même endroit, on ne pourrait pas passer.)
		[Vector3(-10.4, 0.35, 2.0), Vector3(-8.4, 0.35, 2.0), 0.0, 0.0],  # Réserve-G1 bas (sauter)
		[Vector3(-4.0, 1.45, -5.0), Vector3(-4.0, 1.45, -3.0), 0.0, 0.0],  # G1-G2 mi-hauteur (s'accroupir)
		[Vector3(4.0, 1.0, -5.0), Vector3(4.0, 1.0, -3.0), 3.0, 0.0],      # G2-G3 clignotant
		[Vector3(-1.0, 1.0, 2.0), Vector3(1.0, 1.0, 2.0), 4.0, 1.5],       # Hall-G2 clignotant
	]
	for i in lasers.size():
		var l: Array = lasers[i]
		var laser: Node3D = LaserScript.new()
		laser.name = "Laser_%d" % i
		laser.setup(l[0], l[1], l[2], l[3])
		add_child(laser)


func _build_collection() -> void:
	# La statue de 300 kg, au centre de G2 (sur son socle, derrière les cordons).
	_furniture("pedestal", 0.0, -5.0, 0.0, 0.05)
	_loot("Statue de l'Empereur", 6000, 300.0, Vector3(1.0, 1.5, 1.2), 0.5, Color(0.62, 0.4, 0.18), Vector3(0.0, 1.85, -5.0), 0.0, "statue")
	# Les tableaux, accrochés aux murs des galeries.
	var paintings := [
		["Grand tableau", 3000, Vector3(1.6, 1.2, 0.08), Vector3(-8.0, 1.9, -9.8), 0.0],
		["Portrait de la comtesse", 2000, Vector3(0.9, 1.2, 0.08), Vector3(8.0, 1.9, -9.8), 0.0],
		["Paysage marin", 1800, Vector3(1.4, 0.9, 0.08), Vector3(-11.8, 1.9, -5.0), 90.0],
		["Nature morte", 1200, Vector3(1.0, 0.8, 0.08), Vector3(11.8, 1.9, -5.0), -90.0],
	]
	for p in paintings:
		_loot(p[0], p[1], 6.0, p[2], 1.2, Color(0.8, 0.3, 0.3), p[3], p[4], "painting")
	# Le trésor : vitrines à briser (couronne, masque), œuf de dinosaure, vases antiques.
	var case_a: Node3D = DisplayCaseScript.new()
	case_a.name = "Vitrine_0"
	case_a.position = Vector3(8.0, 0.05, -5.0)
	add_child(case_a)
	_loot("Couronne royale", 3000, 0.8, Vector3(0.3, 0.25, 0.3), 0.4, Color(1.0, 0.8, 0.2), case_a.shelf_point(-0.3) + Vector3(0, 0.13, 0), 0.0, "crown")
	_loot("Masque doré", 2500, 0.9, Vector3(0.3, 0.4, 0.2), 0.4, Color(1.0, 0.8, 0.2), case_a.shelf_point(0.3) + Vector3(0, 0.2, 0), 0.0, "goldMask")
	_furniture("pedestal", -8.0, -5.0, 0.0, 0.05)
	_loot("Œuf de dinosaure", 2000, 8.0, Vector3(0.4, 0.5, 0.4), 1.0, Color(0.62, 0.55, 0.45), Vector3(-8.0, 1.35, -5.0), 0.0, "fossilEgg")
	for x in [-9.5, 9.5]:
		_furniture("pedestal", x, -8.5, 0.0, 0.05)
		_loot("Vase antique", 1500, 5.0, Vector3(0.45, 0.7, 0.45), 2.0, Color(0.3, 0.5, 0.95), Vector3(x, 1.45, -8.5), 0.0, "vase")
