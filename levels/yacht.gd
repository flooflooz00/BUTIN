extends "res://levels/level_base.gd"
## « Le yacht » (le contrat le plus dur, entrée payante).
##
## Un yacht de luxe amarré dans la marina, la nuit. On monte à bord par la passerelle
## (côté quai, au sud). Le bateau tangue : tout ce qui est posé sur le pont glisse.
## - à l'arrière (ouest) : le pont-piscine (jacuzzi, transats, bar) et l'escalier du pont supérieur ;
## - au milieu : le grand salon (l'aquarium et son poisson rare, le butin vedette) ;
## - à l'avant (est) : le pont soleil ;
## - en haut : la timonerie (la barre, le coffre du capitaine, l'alarme et la console des caméras).
## Quatre gardes : deux sur le pont, un dans le salon, un sur le quai.

const YachtBodyScript := preload("res://levels/yacht_body.gd")
const CameraScript := preload("res://levels/security_camera.gd")
const ConsoleScript := preload("res://levels/security_console.gd")

## Le yacht pivote autour de ce point : le bout de la passerelle, qui reste ainsi en place.
const PIVOT := Vector3(-7.0, 0.2, 4.0)
const DECK := 0.2
const UPPER := 2.75
const COLOR_HULL := Color(0.93, 0.93, 0.9)
const COLOR_NAVY := Color(0.06, 0.1, 0.25)
const COLOR_TEAK := Color(0.72, 0.5, 0.3)
const COLOR_CABIN := Color(0.95, 0.94, 0.9)
const COLOR_CARPET := Color(0.2, 0.25, 0.45)
const COLOR_QUAY := Color(0.55, 0.52, 0.48)
const COLOR_WATER := Color(0.03, 0.1, 0.2)
const COLOR_GLASS := Color(0.1, 0.18, 0.3)

const MATERIALS := {
	"Aquarium et son poisson rare": "glass", "Champagne millésimé": "glass", "Lion en bronze": "metal",
	"Tableau de maître": "wood", "Bijoux": "metal", "Montre en or": "metal", "Liasse de billets": "soft",
	"Coffre du capitaine": "metal", "Perroquet du capitaine": "metal",
}

var yacht: AnimatableBody3D
## Hôte : les objets posés pour de bon (petits objets, tableaux accrochés) et leur place
## sur le bateau : ils suivent le roulis exactement, au lieu de rebondir sur le pont.
var _riding := {}


func _init() -> void:
	player_spawn = Vector3(-14.0, 0.1, 15.0)
	player_spawn_yaw = deg_to_rad(-30.0)
	loot_materials = MATERIALS
	surface_patterns = {
		COLOR_QUAY: ["pavers", 1.5], COLOR_TEAK: ["planks", 1.2], COLOR_CARPET: ["carpet", 1.0],
		COLOR_CABIN: ["plaster", 2.0],
	}
	guard_routes = [
		# Le pont, de l'arrière à l'avant, côté large (nord).
		[Vector3(-12.5, DECK + 0.1, -2.6), Vector3(12.0, DECK + 0.1, -3.2), Vector3(12.0, DECK + 0.1, 3.0)],
		# Le grand salon.
		[Vector3(-4.5, DECK + 0.1, 1.8), Vector3(4.0, DECK + 0.1, 1.5), Vector3(0.0, DECK + 0.1, -1.8)],
		# Le pont supérieur.
		[Vector3(-5.0, UPPER + 0.1, 0.0), Vector3(1.0, UPPER + 0.1, 2.6), Vector3(1.0, UPPER + 0.1, -2.6)],
		# Le quai.
		[Vector3(-20.0, 0.1, 7.0), Vector3(14.0, 0.1, 7.0)],
	]


func _ready() -> void:
	seed(7777)
	_build_environment()
	_build_marina()
	yacht = YachtBodyScript.new()
	yacht.name = "Yacht"
	yacht.position = PIVOT
	add_child(yacht)
	_build_hull()
	_build_salon()
	_build_upper_deck()
	_build_decks()
	_build_security()
	# (Le boîtier sur le mur de la timonerie côté quai : l'avant est vitré.)
	_place_alarm(Vector3(4.6, UPPER + 1.3, 2.2 - 0.1), 180.0, Vector3(4.0, UPPER + 2.55, 0.0))
	alarm.reparent(yacht, true) # L'alarme tangue avec le bateau.
	_place_getaway(Vector3(-7.0, 0.04, 17.0), Vector3(-7.0, 1.0, 13.25), Vector3(12.0, 0.04, 18.0))
	_build_loot()
	_build_navigation()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.05, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.75)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.28)
	env.fog_density = 0.01
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.5
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-45.0, 160.0, 0.0)
	add_child(moon)


## Un morceau du yacht (dans le repère du monde, au repos) : visible, et solide si besoin.
func _part(size: Vector3, world_pos: Vector3, color := COLOR_CABIN, solid := true, yaw := 0.0, roll := 0.0) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if surface_patterns.has(color):
		Surfaces.apply(mat, surface_patterns[color][0], surface_patterns[color][1])
	box.material = mat
	mesh.mesh = box
	mesh.position = world_pos - PIVOT
	mesh.rotation = Vector3(0.0, deg_to_rad(yaw), deg_to_rad(roll))
	yacht.add_child(mesh)
	if solid:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		col.position = mesh.position
		col.rotation = mesh.rotation
		yacht.add_child(col)
	return mesh


## Un mur invisible du yacht (garde-corps, pour ne pas tomber à l'eau).
func _rail_wall(size: Vector3, world_pos: Vector3) -> void:
	_part(size, world_pos, Color.BLACK).visible = false


## Un meuble ou un décor posé sur le yacht (il tangue avec lui).
func _prop(model: String, world_pos: Vector3, yaw := 0.0, solid := true) -> void:
	var visual := Props.model("butin_props/" + model, 1.0)
	visual.position = world_pos - PIVOT
	visual.rotation_degrees.y = yaw
	yacht.add_child(visual)
	if solid:
		var size: Vector3 = visual.get_meta("size")
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		col.position = visual.position + Vector3(0.0, size.y / 2.0, 0.0)
		col.rotation_degrees.y = yaw
		yacht.add_child(col)


func _yacht_light(world_pos: Vector3, energy: float, light_range: float, color := COLOR_LAMP) -> void:
	var light := OmniLight3D.new()
	light.position = world_pos - PIVOT
	light.light_color = color
	light.light_energy = energy
	light.omni_range = light_range
	yacht.add_child(light)


func _build_marina() -> void:
	# Le quai (au sud), l'eau tout autour, et un fond pour ce qui tombe à l'eau.
	_block(Vector3(90.0, 1.6, 40.0), Vector3(0.0, -0.8, 25.0), COLOR_QUAY).set_meta("surface", "concrete")
	_block(Vector3(90.0, 0.04, 6.0), Vector3(0.0, 0.02, 17.5), Color(0.13, 0.13, 0.16)).set_meta("surface", "concrete")
	var water := _block(Vector3(90.0, 0.2, 60.0), Vector3(0.0, -1.5, -25.0), COLOR_WATER, 0.05, false)
	_glow(water, Color(0.03, 0.08, 0.18), 0.35)
	_block(Vector3(90.0, 0.2, 60.0), Vector3(0.0, -3.0, -25.0), Color(0.05, 0.08, 0.1)) # Le fond
	# Le bord du quai : un garde-corps invisible, sauf devant la passerelle.
	_invisible(Vector3(31.7, 1.2, 0.2), Vector3(-24.05, 0.6, 5.1))
	_invisible(Vector3(50.8, 1.2, 0.2), Vector3(19.6, 0.6, 5.1))
	_block(Vector3(90.0, 0.06, 0.25), Vector3(0.0, 0.03, 5.2), Color(1.0, 0.72, 0.0), 0.8, false)
	# La passerelle, du quai au pont.
	# (Une rampe douce, du quai au pont : pas de marche où l'on bute.)
	var gangway := _block(Vector3(2.0, 0.08, 1.95), Vector3(PIVOT.x, 0.06, 4.65), Color(0.85, 0.85, 0.82), 0.5)
	gangway.rotation.x = atan2(0.2, 1.9)
	for side in [-1.0, 1.0]:
		_block(Vector3(0.05, 0.9, 1.4), Vector3(PIVOT.x + side, 0.6, 4.65), Color(0.75, 0.75, 0.78), 0.5, false)
	# Réverbères et bittes d'amarrage.
	for x in [-22.0, -12.0, -2.0, 8.0, 18.0]:
		_block(Vector3(0.14, 4.0, 0.14), Vector3(x, 2.0, 6.0), Color(0.15, 0.15, 0.17), 0.6)
		_light(Vector3(x, 3.9, 6.0), 2.2, 11.0, false)
		Props.place(self, "butin_props/bollard", Vector3(x + 2.0, 0.0, 5.6), 0.0, 1.0)
	# D'autres bateaux amarrés plus loin (du décor).
	for spot in [[Vector3(-28.0, 0.0, -2.0), Color(0.9, 0.9, 0.95)], [Vector3(24.0, 0.0, -1.5), Color(0.75, 0.15, 0.12)]]:
		var hull := _block(Vector3(10.0, 1.4, 4.0), spot[0] + Vector3(0.0, -0.5, 0.0), spot[1], 0.6)
		hull.rotation_degrees.y = randf_range(-5.0, 5.0)
		_block(Vector3(4.0, 1.4, 3.0), spot[0] + Vector3(-1.0, 0.9, 0.0), Color(0.95, 0.95, 0.95), 0.6, false)
	var sign := Label3D.new()
	sign.text = "MARINA DU CAP D'OR"
	sign.font_size = 110
	sign.outline_size = 16
	sign.modulate = Color(1.0, 0.85, 0.5)
	sign.position = Vector3(10.0, 3.2, 21.0)
	sign.rotation_degrees.y = 180.0
	add_child(sign)


func _invisible(size: Vector3, pos: Vector3) -> void:
	_block(size, pos, Color.BLACK).get_child(0).visible = false


func _build_hull() -> void:
	# La coque, blanche avec une bande bleu marine, et sa proue en pointe (à l'est).
	_part(Vector3(28.0, 1.8, 8.0), Vector3(0.0, DECK - 0.9, 0.0), COLOR_HULL)
	_part(Vector3(5.66, 1.8, 5.66), Vector3(14.0, DECK - 0.9, 0.0), COLOR_HULL, true, 45.0)
	_part(Vector3(28.06, 0.25, 8.06), Vector3(0.0, DECK - 0.45, 0.0), COLOR_NAVY, false)
	# Le pont en teck.
	_part(Vector3(27.8, 0.04, 7.8), Vector3(0.0, DECK + 0.01, 0.0), COLOR_TEAK, false)
	_part(Vector3(5.5, 0.04, 5.5), Vector3(14.0, DECK + 0.01, 0.0), COLOR_TEAK, false, 45.0)
	var name_tag := Label3D.new()
	name_tag.text = "LE MAGOT II"
	name_tag.font_size = 120
	name_tag.outline_size = 12
	name_tag.modulate = COLOR_NAVY
	name_tag.position = Vector3(-14.04, DECK - 0.6, 0.0) - PIVOT
	name_tag.rotation_degrees.y = -90.0
	yacht.add_child(name_tag)
	# Le garde-corps : des montants et une lisse, et des murs invisibles (ouverts à la passerelle).
	# (Côté quai, le garde-corps s'ouvre devant la passerelle : x de -8,2 à -5,8.)
	var rail := Color(0.8, 0.82, 0.85)
	_part(Vector3(28.0, 0.05, 0.05), Vector3(0.0, DECK + 1.0, -3.95), rail, false)
	_part(Vector3(5.8, 0.05, 0.05), Vector3(-11.1, DECK + 1.0, 3.95), rail, false)
	_part(Vector3(19.8, 0.05, 0.05), Vector3(4.1, DECK + 1.0, 3.95), rail, false)
	for z in [-3.95, 3.95]:
		for i in 15:
			var x := -13.9 + i * 2.0
			if z > 0.0 and x > -8.3 and x < -5.7:
				x = -8.2 if x < -7.0 else -5.8 # Les montants bordent l'ouverture.
			_part(Vector3(0.05, 1.0, 0.05), Vector3(x, DECK + 0.5, z), rail, false)
	_rail_wall(Vector3(28.0, 1.2, 0.1), Vector3(0.0, DECK + 0.6, -3.98))
	_rail_wall(Vector3(5.8, 1.2, 0.1), Vector3(-11.1, DECK + 0.6, 3.98))
	_rail_wall(Vector3(19.8, 1.2, 0.1), Vector3(4.1, DECK + 0.6, 3.98))
	_rail_wall(Vector3(0.1, 1.2, 8.0), Vector3(-13.98, DECK + 0.6, 0.0))
	_rail_wall(Vector3(0.1, 1.2, 8.0), Vector3(14.6, DECK + 0.6, 0.0))
	for x in [-10.0, 0.0, 10.0]:
		_prop("lifebuoy", Vector3(x, DECK + 0.3, 3.97), 0.0, false)


func _build_salon() -> void:
	# Le grand salon : x de -6 à 6, z de -3 à 3. Portes à l'arrière et à l'avant (au milieu).
	var h := 2.45
	var t := 0.15
	_part(Vector3(12.0, 0.03, 6.0), Vector3(0.0, DECK + 0.03, 0.0), COLOR_CARPET, false)
	for z in [-3.0, 3.0]:
		_part(Vector3(12.0, h, t), Vector3(0.0, DECK + h / 2.0, z), COLOR_CABIN)
		# Les grandes baies vitrées, éclairées de l'intérieur.
		for x in [-4.0, 0.0, 4.0]:
			var window := _part(Vector3(2.6, 1.1, 0.02), Vector3(x, DECK + 1.5, z + signf(z) * 0.09), COLOR_GLASS, false)
			var mat := (window.mesh as BoxMesh).material as StandardMaterial3D
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.75, 0.45)
			mat.emission_energy_multiplier = 0.5
	for x in [-6.0, 6.0]:
		_part(Vector3(t, h, 2.1), Vector3(x, DECK + h / 2.0, -1.95))
		_part(Vector3(t, h, 2.1), Vector3(x, DECK + h / 2.0, 1.95))
		_part(Vector3(t, h - 2.1, 1.8), Vector3(x, DECK + 2.1 + (h - 2.1) / 2.0, 0.0), COLOR_CABIN)
	# Les meubles.
	_prop("rugRectangle", Vector3(-1.5, DECK + 0.05, 0.0), 90.0, false)
	_prop("loungeSofa", Vector3(-2.5, DECK + 0.05, -2.3), 0.0)
	_prop("loungeSofa", Vector3(-2.5, DECK + 0.05, 2.3), 180.0)
	_prop("tableCoffee", Vector3(-2.5, DECK + 0.05, 0.0), 0.0)
	_prop("pottedPlant", Vector3(-5.5, DECK + 0.05, -2.5), 0.0)
	_prop("pottedPlant", Vector3(5.5, DECK + 0.05, 2.5), 0.0)
	_prop("cabinetTelevision", Vector3(2.2, DECK + 0.05, 2.6), 180.0)
	for x in [-3.5, 2.5]:
		_yacht_light(Vector3(x, DECK + 2.2, 0.0), 1.6, 7.0)


func _build_upper_deck() -> void:
	# Le pont supérieur, au-dessus du salon (x de -6,5 à 6).
	_part(Vector3(12.5, 0.15, 7.0), Vector3(-0.25, UPPER - 0.075, 0.0), COLOR_CABIN)
	_part(Vector3(12.3, 0.03, 6.8), Vector3(-0.25, UPPER + 0.01, 0.0), COLOR_TEAK, false)
	# Garde-corps du pont supérieur (ouvert en haut de l'escalier, au nord-ouest).
	_rail_wall(Vector3(12.5, 1.1, 0.1), Vector3(-0.25, UPPER + 0.55, 3.5))
	_rail_wall(Vector3(10.9, 1.1, 0.1), Vector3(0.55, UPPER + 0.55, -3.5))
	_rail_wall(Vector3(0.1, 1.1, 5.4), Vector3(-6.5, UPPER + 0.55, 0.8))
	_rail_wall(Vector3(0.1, 1.1, 7.0), Vector3(6.0, UPPER + 0.55, 0.0))
	for z in [-3.5, 3.5]:
		_part(Vector3(12.5, 0.05, 0.05), Vector3(-0.25, UPPER + 1.0, z), Color(0.8, 0.82, 0.85), false)
	# L'escalier : une rampe invisible (pour les pieds) et des marches (pour les yeux).
	var from := Vector3(-12.0, DECK, -2.8)
	var to := Vector3(-6.4, UPPER, -2.8)
	var length := Vector2(to.x - from.x, to.y - from.y).length()
	var angle := rad_to_deg(atan2(to.y - from.y, to.x - from.x))
	var ramp := _part(Vector3(length, 0.1, 1.8), (from + to) / 2.0 + Vector3(0.0, -0.05, 0.0), Color.BLACK, true, 0.0, angle)
	ramp.visible = false
	for i in 12:
		var x := lerpf(from.x, to.x, (i + 0.5) / 12.0)
		var y := lerpf(from.y, to.y, (i + 1.0) / 12.0)
		_part(Vector3(0.5, 0.06, 1.8), Vector3(x, y - 0.03, -2.8), COLOR_TEAK, false)
	_part(Vector3(length, 0.05, 0.05), (from + to) / 2.0 + Vector3(0.0, 0.95, 0.9), Color(0.8, 0.82, 0.85), false, 0.0, angle)
	# La timonerie : x de 2 à 6, z de -2,2 à 2,2, porte côté arrière.
	var h := 2.2
	_part(Vector3(4.0, h, 0.12), Vector3(4.0, UPPER + h / 2.0, -2.2))
	_part(Vector3(4.0, h, 0.12), Vector3(4.0, UPPER + h / 2.0, 2.2))
	# L'avant : un muret, le pare-brise (solide : on ne tombe pas par là), et le haut.
	_part(Vector3(0.12, 1.1, 4.4), Vector3(6.0, UPPER + 0.55, 0.0))
	_part(Vector3(0.12, 0.3, 4.4), Vector3(6.0, UPPER + 2.05, 0.0))
	_part(Vector3(0.12, h, 1.3), Vector3(2.0, UPPER + h / 2.0, -1.55))
	_part(Vector3(0.12, h, 1.3), Vector3(2.0, UPPER + h / 2.0, 1.55))
	_part(Vector3(0.12, h - 2.0, 1.8), Vector3(2.0, UPPER + 2.0 + (h - 2.0) / 2.0, 0.0), COLOR_CABIN)
	_part(Vector3(4.3, 0.12, 4.7), Vector3(4.0, UPPER + h + 0.06, 0.0), COLOR_CABIN)
	var windshield := _part(Vector3(0.04, 0.8, 4.3), Vector3(6.0, UPPER + 1.5, 0.0), COLOR_GLASS, true)
	# Une vitre teintée : on voit la nuit à travers.
	var glass_mat := (windshield.mesh as BoxMesh).material as StandardMaterial3D
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.albedo_color = Color(0.3, 0.45, 0.6, 0.25)
	glass_mat.roughness = 0.05
	_prop("helm", Vector3(5.3, UPPER, 0.0), -90.0)
	_yacht_light(Vector3(4.0, UPPER + 1.9, 0.0), 1.3, 5.0)


func _build_decks() -> void:
	# Le pont-piscine, à l'arrière : jacuzzi, transats, bar.
	_part(Vector3(2.4, 0.6, 2.4), Vector3(-10.0, DECK + 0.3, -0.2), COLOR_HULL)
	var pool := _part(Vector3(2.1, 0.05, 2.1), Vector3(-10.0, DECK + 0.58, -0.2), Color(0.2, 0.7, 0.9), false)
	var pool_mat := (pool.mesh as BoxMesh).material as StandardMaterial3D
	pool_mat.emission_enabled = true
	pool_mat.emission = Color(0.2, 0.7, 1.0)
	pool_mat.emission_energy_multiplier = 1.5
	_yacht_light(Vector3(-10.0, DECK + 1.0, -0.2), 1.5, 4.0, Color(0.4, 0.8, 1.0))
	_prop("sunLounger", Vector3(-9.2, DECK + 0.05, 2.9), 90.0)
	_prop("counter", Vector3(-12.6, DECK + 0.05, 2.9), 0.0)
	# Le pont soleil, à l'avant.
	for z in [-2.0, 0.0, 2.0]:
		_prop("sunLounger", Vector3(9.5, DECK + 0.05, z), 90.0)
	_yacht_light(Vector3(-9.0, DECK + 2.0, -1.0), 1.4, 9.0)
	_yacht_light(Vector3(10.0, DECK + 2.0, 0.0), 1.2, 9.0)


func _build_security() -> void:
	var console: Node3D = ConsoleScript.new()
	console.name = "Console"
	console.position = Vector3(3.0, UPPER + 0.05, -1.7) - PIVOT
	yacht.add_child(console)
	var cameras := [
		[Vector3(5.7, DECK + 2.2, -2.7), 45.0, 45.0, 0.0],   # Dans le salon, vers l'arrière
		[Vector3(-6.3, DECK + 2.3, 2.7), -135.0, 40.0, 2.0], # Sur le pont-piscine
	]
	for i in cameras.size():
		var c: Array = cameras[i]
		var cam: Node3D = CameraScript.new()
		cam.name = "Camera_%d" % i
		cam.position = c[0] - PIVOT
		cam.setup(c[1] + 180.0, c[2], c[3])
		yacht.add_child(cam)


## Fixe un objet au bateau (seulement chez l'hôte : les invités suivent ses positions).
func _ride(item: RigidBody3D) -> void:
	if not Net.is_host():
		return
	item.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	item.freeze = true
	_riding[item] = yacht.global_transform.affine_inverse() * item.global_transform


func _physics_process(_delta: float) -> void:
	var held := get_tree().get_nodes_in_group(&"joueurs").map(func(p: Node) -> Variant: return p.get("held"))
	for item in _riding.keys():
		if item in held:
			item.freeze = false # Un joueur l'a attrapé : c'est lui qui le porte maintenant.
		# Pris par un joueur (rangé dans le sac, ou porté) : il ne suit plus le bateau.
		if not is_instance_valid(item) or item.get("stowed") or not item.freeze or item.get("carried_by_someone"):
			_riding.erase(item)
			continue
		item.global_transform = yacht.global_transform * _riding[item]


func _build_loot() -> void:
	var before := loot_items().size()
	# Le butin vedette : l'aquarium et son poisson rare, contre la cloison avant du salon.
	_loot("Aquarium et son poisson rare", 9000, 180.0, Vector3(1.6, 1.2, 0.6), 1.6, Color(0.15, 0.55, 0.85),
		Vector3(5.4, DECK + 0.62, -1.9), 90.0, "aquarium")
	for z in [2.6, 2.85, 3.1]:
		_loot("Champagne millésimé", 600, 1.5, Vector3(0.14, 0.45, 0.14), 2.0, Color(0.06, 0.18, 0.1), Vector3(-11.0, DECK + 0.25, z), 0.0, "champagne")
	_loot("Lion en bronze", 4000, 12.0, Vector3(0.4, 0.6, 0.48), 0.2, Color(1.0, 0.8, 0.25), Vector3(-0.5, DECK + 0.35, -2.6), 0.0, "statue")
	_loot("Tableau de maître", 2500, 6.0, Vector3(1.0, 0.8, 0.08), 1.2, Color(0.8, 0.3, 0.3), Vector3(0.8, DECK + 0.45, 2.8), 180.0, "painting")
	_loot("Tableau de maître", 2500, 6.0, Vector3(1.0, 0.8, 0.08), 1.2, Color(0.8, 0.3, 0.3), Vector3(-4.5, DECK + 0.45, -2.85), 0.0, "painting")
	_loot("Bijoux", 800, 0.5, Vector3(0.25, 0.14, 0.18), 0.3, Color(1.0, 0.85, 0.2), Vector3(-1.2, DECK + 0.12, 0.6), 0.0, "jewels")
	_loot("Montre en or", 700, 0.3, Vector3(0.15, 0.08, 0.15), 0.8, Color(0.95, 0.75, 0.1), Vector3(-1.0, DECK + 0.1, -0.5), 0.0, "watch")
	for spot in [Vector3(-0.8, DECK + 0.08, 0.1), Vector3(4.6, UPPER + 0.1, -1.6), Vector3(-10.0, DECK + 0.1, -3.0)]:
		_loot("Liasse de billets", 250, 0.2, Vector3(0.16, 0.05, 0.08), 0.0, Color(0.45, 0.72, 0.42), spot, randf() * 90.0, "cash")
	_loot("Coffre du capitaine", 6000, 120.0, Vector3(0.8, 0.8, 0.8), 0.0, Color(0.3, 0.32, 0.35), Vector3(3.0, UPPER + 0.45, 1.6), 180.0, "safe")
	_loot("Perroquet du capitaine", 3500, 4.0, Vector3(0.5, 0.8, 0.5), 0.8, Color(0.85, 0.2, 0.15), Vector3(-9.5, DECK + 0.45, -2.8), 0.0, "parrotCage", "perroquet")
	# À bord, tout glisse : le butin a très peu d'adhérence sur le pont ciré.
	var slippery := PhysicsMaterial.new()
	slippery.friction = Tuning.YACHT_DECK_FRICTION
	var items := loot_items()
	for i in range(before, items.size()):
		var item := items[i] as RigidBody3D
		# (Sauf les petits objets posés sur les tables : ils resteraient pas longtemps entiers.)
		if not item.call("is_small"):
			item.physics_material_override = slippery
		# Ça glisse, mais ça ne tournoie pas : le roulis ferait toupiller les objets légers.
		item.angular_damp = Tuning.YACHT_ANGULAR_DAMP
		if item.call("is_small") or item.get("item_name") in ["Tableau de maître", "Champagne millésimé"]:
			_ride(item)
