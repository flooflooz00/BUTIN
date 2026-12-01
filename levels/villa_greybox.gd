extends Node3D
## « La villa du notaire ».
## Tout est construit par le code pour pouvoir modifier la carte facilement :
## les murs, sols et toit sont des blocs, les meubles, la végétation et le butin des modèles BUTIN faits dans Blender (tools/blender/).
## Plan : maison de 16 x 12 m centrée sur l'origine, porte d'entrée au sud,
## bureau fermé au nord-ouest, cuisine au nord-est, salon au sud-est, camionnette garée au sud.

const LootScript := preload("res://loot/loot_item.gd")
const ZoneScript := preload("res://core/extraction_zone.gd")
const Props := preload("res://levels/props.gd")
const Tuning := preload("res://core/tuning.gd")
const GlassScript := preload("res://levels/breakable_glass.gd")
const AlarmScript := preload("res://core/alarm.gd")

const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 0.2
## Hauteur du plancher de l'étage.
const FLOOR2 := WALL_HEIGHT + 0.2
## L'escalier monte du hall (bas, à l'est) vers l'étage (haut, à l'ouest), le long du bureau.
const STAIRS_BOTTOM_X := 1.6
const STAIRS_TOP_X := -2.2
const STAIRS_Z := 0.0
const STAIRS_WIDTH := 1.8

# Palette de la direction artistique : nuit bleutée dehors, lumière chaude dedans, butin vif.
const COLOR_WALL := Color(0.85, 0.79, 0.69)
const COLOR_WALL_OUTSIDE := Color(0.62, 0.6, 0.66)
const COLOR_ROOF := Color(0.42, 0.23, 0.2)
const COLOR_PARQUET := Color(0.54, 0.35, 0.24)
const COLOR_LAWN := Color(0.16, 0.27, 0.17)
const COLOR_ASPHALT := Color(0.13, 0.13, 0.16)
const COLOR_WINDOW_LIT := Color(1.0, 0.62, 0.28)
const COLOR_LAMP := Color(1.0, 0.78, 0.5)

## Matière de chaque objet de butin : elle choisit le bruit qu'il fait en se cognant.
const LOOT_MATERIALS := {
	"Bijoux": "metal", "Montre en or": "metal", "Coffre-fort": "metal",
	"Vase Ming": "glass", "Télévision": "glass",
	"Tableau": "wood", "Piano à queue": "wood",
	"Collier de diamants": "metal", "Lingot d'or": "metal", "Statue en bronze": "metal", "Guitare de collection": "wood",
	"Console de jeu": "plastic", "Ordinateur portable": "plastic",
}

var player_spawn := Vector3(0.0, 0.1, 9.0)
var player_spawn_yaw := 0.0 # Regarde vers le nord, donc vers la maison.
var extraction_zone: ZoneScript
## Là où il faut se tenir (derrière le fourgon de sécurité) pour libérer un coéquipier attrapé.
var security_van_door := Vector3.ZERO
## L'alarme : boîtier près de l'entrée, sirène sur la façade.
var alarm: AlarmScript
## Routes de patrouille des gardes : une liste de points par garde, parcourue en aller-retour.
## Les points du jardin entre lesquels le chien se promène : les côtés et l'arrière de la maison.
## Il garde ainsi la baie vitrée (ouest) et la porte de derrière (est) ; le devant, par où
## arrivent les braqueurs, reste l'approche discrète.
var dog_roam_points: Array[Vector3] = [
	Vector3(10.0, 0.1, -12.0), Vector3(13.0, 0.1, -3.0), Vector3(13.0, 0.1, 4.0), Vector3(-13.0, 0.1, 4.0),
	Vector3(-13.0, 0.1, -3.0), Vector3(-10.0, 0.1, -12.0), Vector3(0.0, 0.1, -11.0),
]
var guard_routes: Array = [
	# Garde de l'intérieur : salon, cuisine, puis le bureau du notaire.
	[Vector3(5.0, 0.1, 4.0), Vector3(5.0, 0.1, -4.1), Vector3(-3.25, 0.1, 0.5), Vector3(-5.5, 0.1, -3.0)],
	# Garde de l'extérieur : fait le tour par l'arrière de la maison.
	[Vector3(11.0, 0.1, 3.0), Vector3(11.0, 0.1, -9.0), Vector3(-11.0, 0.1, -9.0), Vector3(-11.0, 0.1, 3.0)],
	# Le garde de l'étage : la salle de jeux, la chambre et la salle de musique.
	[Vector3(-5.0, FLOOR2 + 0.1, 3.0), Vector3(5.5, FLOOR2 + 0.1, 0.5), Vector3(4.5, FLOOR2 + 0.1, -3.0), Vector3(-4.0, FLOOR2 + 0.1, -3.5)],
]


func _ready() -> void:
	# Même « hasard » sur tous les ordinateurs : en multijoueur, chacun construit la villa
	# de son côté, et elle doit être identique partout (rotation des buissons, des arbres…).
	seed(20261130)
	_build_environment()
	_build_ground()
	_build_house()
	_build_roof()
	_build_windows()
	_build_furniture()
	_build_alarm()
	_build_garden()
	_spawn_loot()
	_build_van()
	_build_navigation()


# --- Ambiance -----------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.42, 0.7)
	env.ambient_light_energy = 0.45
	# Rendu plus « fini » : étalonnage, halo autour des lumières, ombres de contact, brume de nuit.
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.5
	env.fog_enabled = true
	env.fog_light_color = Color(0.1, 0.12, 0.25)
	env.fog_density = 0.012
	# Style BUTIN : couleurs un peu plus franches et contrastées.
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.45
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(moon)

	# Plafonniers : un modèle de lampe et une lumière chaude qui fait des ombres.
	for pos in [Vector3(-4.0, 0.0, -3.5), Vector3(4.0, 0.0, -2.5), Vector3(0.0, 0.0, 3.0), Vector3(5.5, 0.0, 2.5)]:
		var lamp := Props.place(self, "butin_props/lampSquareCeiling", Vector3(pos.x, WALL_HEIGHT - 0.5, pos.z), 0.0, 1.0, false)
		Props.no_shadows(lamp)
		_light(Vector3(pos.x, WALL_HEIGHT - 0.6, pos.z), 1.5, 8.0, true)
	# Plafonniers de l'étage (sans ombres, pour rester léger).
	for pos in [Vector3(-4.0, 0.0, -3.6), Vector3(4.0, 0.0, -3.6), Vector3(-3.5, 0.0, 3.0), Vector3(4.0, 0.0, 3.0)]:
		var lamp := Props.place(self, "butin_props/lampSquareCeiling", Vector3(pos.x, FLOOR2 + WALL_HEIGHT - 0.5, pos.z), 0.0, 1.0, false)
		Props.no_shadows(lamp)
		_light(Vector3(pos.x, FLOOR2 + WALL_HEIGHT - 0.6, pos.z), 1.3, 7.0, false)


func _light(pos: Vector3, energy: float, light_range: float, shadows: bool) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = COLOR_LAMP
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = shadows
	add_child(light)


# --- Blocs de construction ------------------------------------------------------

func _block(size: Vector3, pos: Vector3, color: Color, roughness := 0.9, solid := true) -> Node3D:
	var root: Node3D
	if solid:
		root = StaticBody3D.new()
	else:
		root = Node3D.new()
	root.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	box.material = mat
	mesh.mesh = box
	root.add_child(mesh)
	if solid:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		root.add_child(col)
	add_child(root)
	return root


func _wall(size_xz: Vector2, center_xz: Vector2) -> void:
	_block(Vector3(size_xz.x, WALL_HEIGHT, size_xz.y), Vector3(center_xz.x, WALL_HEIGHT / 2.0, center_xz.y), COLOR_WALL)


func _build_ground() -> void:
	# La métadonnée « surface » choisit le bruit des pas (voir core/sfx.gd).
	_block(Vector3(60.0, 0.2, 60.0), Vector3(0.0, -0.1, 0.0), COLOR_LAWN).set_meta("surface", "grass") # Pelouse
	_block(Vector3(16.0, 0.05, 12.0), Vector3(0.0, 0.025, 0.0), COLOR_PARQUET, 0.6).set_meta("surface", "wood") # Parquet
	_block(Vector3(3.0, 0.04, 14.0), Vector3(0.0, 0.02, 13.0), Color(0.3, 0.3, 0.34)).set_meta("surface", "concrete") # Allée
	_block(Vector3(60.0, 0.05, 6.0), Vector3(0.0, 0.025, 23.0), COLOR_ASPHALT).set_meta("surface", "concrete") # Rue
	# Pointillés blancs au milieu de la rue.
	for i in 12:
		_block(Vector3(1.6, 0.01, 0.15), Vector3(-27.5 + i * 5.0, 0.055, 23.0), Color(0.85, 0.85, 0.8), 0.9, false)


func _build_house() -> void:
	var t := WALL_THICKNESS
	# Murs extérieurs.
	_wall(Vector2(16.0, t), Vector2(0.0, -6.0)) # Nord
	# Ouest, avec une baie vitrée de 3 m dans le salon (z de 1,5 à 4,5).
	_wall(Vector2(t, 7.5), Vector2(-8.0, -2.25))
	_wall(Vector2(t, 1.5), Vector2(-8.0, 5.25))
	_block(Vector3(t, 0.8, 3.0), Vector3(-8.0, 2.6, 3.0), COLOR_WALL) # Linteau
	var glass: GlassScript = GlassScript.new()
	glass.name = "BaieVitree" # Nom fixe : le réseau désigne les objets par leur nom.
	glass.setup(Vector3(0.06, 2.15, 3.0))
	glass.position = Vector3(-8.0, 1.125, 3.0)
	add_child(glass)
	# Cadre blanc de la baie vitrée (il reste quand la vitre casse).
	var frame_color := Color(0.95, 0.95, 0.92)
	for z in [1.55, 4.45]:
		_block(Vector3(0.24, 2.2, 0.1), Vector3(-8.0, 1.1, z), frame_color, 0.6, false)
	_block(Vector3(0.24, 0.1, 3.0), Vector3(-8.0, 2.2, 3.0), frame_color, 0.6, false)
	# Est, avec la porte de derrière (z de -4 à -2), côté salle à manger.
	_wall(Vector2(t, 2.0), Vector2(8.0, -5.0))
	_wall(Vector2(t, 8.0), Vector2(8.0, 2.0))
	_block(Vector3(t, 0.8, 2.0), Vector3(8.0, 2.6, -3.0), COLOR_WALL) # Linteau
	# Sud, avec une double porte de 2,6 m au milieu (assez large pour sortir le piano).
	_wall(Vector2(6.7, t), Vector2(-4.65, 6.0))
	_wall(Vector2(6.7, t), Vector2(4.65, 6.0))
	_block(Vector3(2.6, 0.8, t), Vector3(0.0, 2.6, 6.0), COLOR_WALL) # Linteau

	# Bureau au nord-ouest (x de -8 à 0, z de -6 à -1), avec une porte.
	_wall(Vector2(t, 5.0), Vector2(0.0, -3.5))
	_wall(Vector2(4.0, t), Vector2(-6.0, -1.0))
	_wall(Vector2(2.5, t), Vector2(-1.25, -1.0))

	_build_upstairs()


## L'étage : plancher (avec la trémie de l'escalier), murs, pièces, rambardes et escalier.
func _build_upstairs() -> void:
	var t := WALL_THICKNESS
	# Plancher en 4 morceaux autour du trou de l'escalier (la trémie).
	var hole_z0 := STAIRS_Z - STAIRS_WIDTH / 2.0 - 0.05
	var hole_z1 := STAIRS_Z + STAIRS_WIDTH / 2.0 + 0.05
	var hole_x1 := STAIRS_BOTTOM_X + 0.2
	var parts := [
		[-8.2, STAIRS_TOP_X, -6.2, 6.2], [hole_x1, 8.2, -6.2, 6.2],
		[STAIRS_TOP_X, hole_x1, -6.2, hole_z0], [STAIRS_TOP_X, hole_x1, hole_z1, 6.2],
	]
	for part in parts:
		var size := Vector3(part[1] - part[0], 0.1, part[3] - part[2])
		var center := Vector3((part[0] + part[1]) / 2.0, 0.0, (part[2] + part[3]) / 2.0)
		# Dessous : le plafond du rez-de-chaussée. Dessus : le parquet de l'étage.
		_block(size, center + Vector3(0.0, WALL_HEIGHT + 0.05, 0.0), Color(0.78, 0.74, 0.68), 0.9, false)
		_block(size, center + Vector3(0.0, FLOOR2 - 0.05, 0.0), COLOR_PARQUET, 0.6).set_meta("surface", "wood")
	# Plafond de l'étage.
	_block(Vector3(16.4, 0.2, 12.4), Vector3(0.0, FLOOR2 + WALL_HEIGHT + 0.1, 0.0), Color(0.78, 0.74, 0.68))

	# Murs extérieurs de l'étage.
	_wall_up(Vector2(16.0, t), Vector2(0.0, -6.0))
	_wall_up(Vector2(16.0, t), Vector2(0.0, 6.0))
	_wall_up(Vector2(t, 12.0), Vector2(-8.0, 0.0))
	_wall_up(Vector2(t, 12.0), Vector2(8.0, 0.0))
	# Cloison nord (z = -1,2) avec deux portes de 1,6 m (assez larges pour les gardes) :
	# salle de musique (x de -4,2 à -2,6) et chambre (x de 2,8 à 4,4).
	_wall_up(Vector2(3.8, t), Vector2(-6.1, -1.2))
	_wall_up(Vector2(5.4, t), Vector2(0.1, -1.2))
	_wall_up(Vector2(3.6, t), Vector2(6.2, -1.2))
	for door_x in [-3.4, 3.6]:
		_block(Vector3(1.6, 0.8, t), Vector3(door_x, FLOOR2 + 2.6, -1.2), COLOR_WALL)
	# Cloison entre la salle de musique et la chambre.
	_wall_up(Vector2(t, 4.8), Vector2(0.0, -3.6))

	_build_stairs()
	# Rambardes autour de la trémie (le côté ouest reste ouvert : c'est l'arrivée de l'escalier).
	_rail(Vector3(STAIRS_TOP_X + 0.4, FLOOR2, hole_z1 + 0.05), Vector3(hole_x1 + 0.05, FLOOR2, hole_z1 + 0.05))
	_rail(Vector3(hole_x1 + 0.05, FLOOR2, hole_z0), Vector3(hole_x1 + 0.05, FLOOR2, hole_z1 + 0.05))


func _wall_up(size_xz: Vector2, center_xz: Vector2) -> void:
	_block(Vector3(size_xz.x, WALL_HEIGHT, size_xz.y), Vector3(center_xz.x, FLOOR2 + WALL_HEIGHT / 2.0, center_xz.y), COLOR_WALL)


## L'escalier : des marches en bois (pour les yeux) posées sur une rampe invisible
## (pour les pieds) : joueurs, gardes et objets y glissent sans buter sur chaque marche.
## Un piano qui dévale l'escalier, c'est prévu.
func _build_stairs() -> void:
	var rise := FLOOR2 - 0.05
	var run := STAIRS_BOTTOM_X - STAIRS_TOP_X
	var steps := 16
	var wood := Color(0.62, 0.40, 0.22)
	for i in steps:
		var step_top := 0.05 + rise * float(i + 1) / steps
		var x := STAIRS_BOTTOM_X - run * (float(i) + 0.5) / steps
		_block(Vector3(run / steps + 0.03, 0.08, STAIRS_WIDTH), Vector3(x, step_top - 0.04, STAIRS_Z), wood, 0.7, false)
		# Contremarche, plus foncée.
		_block(Vector3(0.03, rise / steps, STAIRS_WIDTH - 0.02), Vector3(x + run / steps / 2.0, step_top - rise / steps / 2.0, STAIRS_Z),
			Color(0.40, 0.24, 0.12), 0.8, false)
	var length := Vector2(run, rise).length()
	var angle := atan2(rise, run)
	var ramp := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, 0.1, STAIRS_WIDTH)
	col.shape = shape
	ramp.add_child(col)
	# Le dessus de la rampe passe par le nez des marches.
	var middle := Vector3((STAIRS_BOTTOM_X + STAIRS_TOP_X) / 2.0, 0.05 + rise / 2.0, STAIRS_Z)
	var normal := Vector3(sin(angle), cos(angle), 0.0)
	ramp.position = middle - normal * 0.05
	ramp.rotation.z = -angle
	ramp.set_meta("surface", "wood")
	add_child(ramp)
	# Main courante côté salon (décor seulement).
	var rail_z := STAIRS_Z + STAIRS_WIDTH / 2.0 + 0.05
	var handrail := _block(Vector3(length, 0.06, 0.06), middle + Vector3(0.0, 0.95, rail_z - STAIRS_Z), Color(0.36, 0.19, 0.09), 0.6, false)
	handrail.rotation.z = -angle
	for i in range(0, steps, 3):
		var x := STAIRS_BOTTOM_X - run * (float(i) + 0.5) / steps
		var y := 0.05 + rise * float(i + 1) / steps
		_block(Vector3(0.05, 0.95, 0.05), Vector3(x, y + 0.47, rail_z), Color(0.36, 0.19, 0.09), 0.6, false)


## Une rambarde d'un point à un autre (au sol) : barreaux, main courante, et une collision
## qui empêche de tomber par le trou de l'escalier.
func _rail(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	var along_x := absf(to.x - from.x) > absf(to.z - from.z)
	var middle := (from + to) / 2.0
	var bar_size := Vector3(length, 0.06, 0.06) if along_x else Vector3(0.06, 0.06, length)
	var dark := Color(0.36, 0.19, 0.09)
	_block(bar_size, middle + Vector3(0.0, 1.0, 0.0), dark, 0.6, false)
	var count := int(length / 0.3)
	for i in count + 1:
		var post := from.lerp(to, float(i) / maxf(count, 1))
		_block(Vector3(0.04, 1.0, 0.04), post + Vector3(0.0, 0.5, 0.0), dark, 0.6, false)
	var wall := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, 1.0, 0.08) if along_x else Vector3(0.08, 1.0, length)
	col.shape = shape
	wall.add_child(col)
	wall.position = middle + Vector3(0.0, 0.5, 0.0)
	add_child(wall)


## Toit à deux pentes et pignons : purement décoratif, il ne bloque rien.
func _build_roof() -> void:
	var half_depth := 6.7
	var slope := deg_to_rad(25.0)
	var rise := half_depth * tan(slope)
	var length := half_depth / cos(slope)
	var base_y := FLOOR2 + WALL_HEIGHT + 0.2
	for side in [-1.0, 1.0]:
		var slab := _block(Vector3(17.2, 0.25, length), Vector3(0.0, base_y + rise / 2.0, side * half_depth / 2.0), COLOR_ROOF, 0.8, false)
		slab.rotation.x = side * slope
	for side in [-1.0, 1.0]:
		var gable := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(12.4, rise, WALL_THICKNESS)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = COLOR_WALL_OUTSIDE
		prism.material = mat
		gable.mesh = prism
		gable.position = Vector3(side * 8.0, base_y + rise / 2.0, 0.0)
		gable.rotation_degrees.y = 90.0
		add_child(gable)


## Fenêtres : lumière chaude vue de dehors, nuit bleue vue de dedans.
func _build_windows() -> void:
	# position sur l'axe du mur, et direction de l'extérieur
	var windows := [
		[Vector3(-5.5, 0, 6.0), Vector3.BACK], [Vector3(-3.0, 0, 6.0), Vector3.BACK],
		[Vector3(3.0, 0, 6.0), Vector3.BACK], [Vector3(5.5, 0, 6.0), Vector3.BACK],
		[Vector3(-5.0, 0, -6.0), Vector3.FORWARD], [Vector3(-2.0, 0, -6.0), Vector3.FORWARD], [Vector3(3.0, 0, -6.0), Vector3.FORWARD],
		[Vector3(8.0, 0, 0.2), Vector3.RIGHT], [Vector3(8.0, 0, 4.5), Vector3.RIGHT],
		[Vector3(-8.0, 0, -3.5), Vector3.LEFT],
	]
	# Les fenêtres de l'étage.
	for w in [[-4.0, -6.0, Vector3.FORWARD], [6.5, -6.0, Vector3.FORWARD], [-5.5, 6.0, Vector3.BACK], [-2.0, 6.0, Vector3.BACK],
			[2.0, 6.0, Vector3.BACK], [5.5, 6.0, Vector3.BACK], [8.0, -3.5, Vector3.RIGHT], [8.0, 2.5, Vector3.RIGHT],
			[-8.0, -3.5, Vector3.LEFT], [-8.0, 2.5, Vector3.LEFT]]:
		windows.append([Vector3(w[0], FLOOR2 + 1.7, w[1]), w[2]])
	for w in windows:
		var center: Vector3 = w[0]
		var out: Vector3 = w[1]
		var along_x := absf(out.z) > 0.5
		var size := Vector3(1.3, 1.3, 0.02) if along_x else Vector3(0.02, 1.3, 1.3)
		var frame_size := size + (Vector3(0.2, 0.2, 0.0) if along_x else Vector3(0.0, 0.2, 0.2))
		if center.y < 0.5:
			center.y = 1.7 # Rez-de-chaussée.
		var offset := WALL_THICKNESS / 2.0 + 0.012
		for dir in [1.0, -1.0]:
			_block(frame_size + out.abs() * 0.01, center + out * dir * (offset - 0.006), Color(0.95, 0.95, 0.92), 0.6, false)
		var lit := _block(size, center + out * offset, COLOR_WINDOW_LIT, 0.3, false)
		_glow(lit, COLOR_WINDOW_LIT, 0.6)
		var night := _block(size, center - out * offset, Color(0.12, 0.18, 0.38), 0.1, false)
		_glow(night, Color(0.12, 0.18, 0.38), 0.4)


func _glow(node: Node3D, color: Color, energy: float) -> void:
	var mesh := node.get_child(0) as MeshInstance3D
	var mat := (mesh.mesh as BoxMesh).material as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy


# --- Alarme ---------------------------------------------------------------------

func _build_alarm() -> void:
	alarm = AlarmScript.new()
	alarm.name = "Alarme"
	add_child(alarm)
	# Le boîtier à droite de la porte d'entrée (côté intérieur), la sirène sur la façade.
	alarm.setup(Vector3(1.85, 1.25, 6.0 - WALL_THICKNESS / 2.0 - 0.04), 180.0,
		Vector3(4.25, 2.35, 6.0 + WALL_THICKNESS / 2.0 + 0.11))


# --- Meubles --------------------------------------------------------------------

func _furniture(model: String, x: float, z: float, yaw := 0.0, y := 0.05, solid := true) -> Node3D:
	return Props.place(self, "butin_props/" + model, Vector3(x, y, z), yaw, 1.0, solid)


func _build_furniture() -> void:
	# Bureau du notaire (nord-ouest).
	_furniture("rugRound", -4.5, -3.2, 0.0, 0.05, false)
	_furniture("desk", -5.0, -5.45)
	_furniture("chairDesk", -5.0, -4.4, 180.0)
	_furniture("lampRoundTable", -4.3, -5.65, 0.0, 0.89, false)
	_furniture("bookcaseOpen", -7.4, -5.62)
	_furniture("bookcaseOpen", -6.5, -5.62)
	_furniture("pottedPlant", -0.6, -5.5)
	_furniture("lampSquareFloor", -7.5, -1.6)
	_light(Vector3(-7.5, 1.7, -1.6), 0.7, 4.0, false)

	# Cuisine (nord-est), le long du mur nord.
	_furniture("kitchenCabinet", 3.1, -5.4)
	_furniture("kitchenSink", 4.05, -5.4)
	_furniture("kitchenStove", 5.0, -5.4)
	_furniture("kitchenCabinet", 5.95, -5.4)
	_furniture("kitchenFridgeLarge", 7.33, -5.45)

	# Salle à manger.
	_furniture("tableCloth", 4.0, -2.2)
	_furniture("chair", 3.4, -1.3, 180.0)
	_furniture("chair", 4.6, -1.3, 180.0)
	_furniture("chair", 3.4, -3.1)
	_furniture("chair", 4.6, -3.1)

	# Salon (sud-est) : canapé tourné vers la télé.
	_furniture("rugRectangle", 5.5, 2.0, 90.0, 0.05, false)
	_furniture("loungeSofa", 3.6, 2.0, 90.0)
	_furniture("tableCoffee", 5.4, 2.0, 90.0)
	_furniture("cabinetTelevision", 7.62, 2.0, -90.0)
	_furniture("lampRoundFloor", 3.5, 4.3)
	_light(Vector3(3.5, 1.7, 4.3), 0.7, 4.0, false)
	_furniture("pottedPlant", 7.4, 5.4)

	# Entrée et côté ouest.
	_furniture("bookcaseClosedWide", -7.62, 0.1, 90.0)
	_furniture("coatRackStanding", 7.5, -1.3) # Près de la porte de derrière, hors du passage.
	_furniture("pottedPlant", -2.0, 5.4)
	_furniture("lampRoundFloor", -7.4, 5.4)
	_light(Vector3(-7.4, 1.7, 5.4), 0.7, 4.0, false)
	_furniture("rugDoormat", 0.0, 6.7, 0.0, 0.01, false)
	_furniture("rugDoormat", 8.7, -3.0, 90.0, 0.01, false) # Porte de derrière

	# --- Étage ---
	var up := FLOOR2
	# Chambre du notaire (nord-est).
	_furniture("bedDouble", 4.0, -4.8, 0.0, up)
	for x in [2.85, 5.15]:
		_furniture("nightstand", x, -5.6, 0.0, up)
		_furniture("lampRoundTable", x, -5.6, 0.0, up + 0.55, false)
	_furniture("wardrobe", 7.6, -3.6, -90.0, up)
	_furniture("dresser", 0.35, -3.0, 90.0, up)
	_furniture("rugRectangle", 4.0, -2.6, 0.0, up + 0.005, false)
	# Salle de musique (nord-ouest).
	_furniture("rugRound", -4.0, -3.6, 0.0, up + 0.005, false)
	_furniture("armchair", -6.6, -2.4, 135.0, up)
	_furniture("bookcaseOpen", -1.0, -5.62, 0.0, up)
	_furniture("lampRoundFloor", -7.4, -5.4, 0.0, up)
	_light(Vector3(-7.4, up + 1.7, -5.4), 0.7, 4.0, false)
	# Salle de jeux (le sud de l'étage).
	_furniture("poolTable", 4.0, 3.0, 0.0, up)
	_furniture("loungeSofa", -5.5, 5.45, 180.0, up)
	_furniture("bookcaseClosedWide", -7.62, 1.5, 90.0, up)
	_furniture("pedestal", -1.0, 4.5, 0.0, up)
	_furniture("pottedPlant", 7.4, 5.4, 0.0, up)
	_furniture("lampRoundFloor", 7.4, 0.0, 0.0, up)
	_light(Vector3(7.4, up + 1.7, 0.0), 0.7, 4.0, false)


# --- Jardin -----------------------------------------------------------------------

func _nature(model: String, x: float, z: float, yaw := 0.0, collision := Vector3.ONE, solid := true) -> void:
	Props.place(self, "butin_props/" + model, Vector3(x, 0.0, z), yaw, 1.0, solid, collision)


func _build_garden() -> void:
	# Arbres autour de la propriété (collision réduite au tronc).
	var trunk := Vector3(0.15, 1.0, 0.15)
	var trees := [
		["tree_oak", -15.0, -12.0], ["tree_default", 15.0, -11.0], ["tree_detailed", -16.0, 2.0],
		["tree_fat", 16.0, 6.0], ["tree_default", -14.0, 12.0], ["tree_oak", 14.0, 13.0],
		["tree_detailed", -5.0, -13.5], ["tree_fat", 6.0, -14.0], ["tree_default", 17.0, -3.0],
	]
	for t in trees:
		_nature(t[0], t[1], t[2], randf() * 360.0, trunk)

	# Haies devant la maison, de part et d'autre de la porte. Les buissons ne tournent que
	# par quarts de tour : leur boîte de collision reste alignée et ne déborde pas sur l'entrée.
	for x in [-6.8, -5.3, -3.8, -2.4, 2.4, 3.8, 5.3, 6.8]:
		_nature("plant_bushDetailed", x, 6.9, randi_range(0, 3) * 90.0, Vector3(0.8, 1.0, 0.8))
	# Fleurs au pied des haies.
	var flowers := ["flower_redA", "flower_yellowA", "flower_purpleA"]
	for i in 10:
		var x := -7.0 + i * 1.55
		if absf(x) > 1.9:
			_nature(flowers[i % 3], x, 7.8, randf() * 360.0, Vector3.ONE, false)

	# Clôture en bois autour du jardin (ouverte côté rue).
	var segment := 3.5
	for i in 12:
		var x := -19.25 + i * segment
		_nature("fence_planks", x, -16.0, 0.0)
	for i in 10:
		var z := -14.25 + i * segment
		_nature("fence_planks", -21.0, z, 90.0)
		_nature("fence_planks", 21.0, z, 90.0)


# --- Butin ---------------------------------------------------------------------------

func _spawn_loot() -> void:
	# nom, valeur ($), masse (kg), taille (m), fragilité, couleur, position, rotation, modèle
	# modèle : le nom d'un modèle de assets/butin_loot/ (fait dans Blender par tools/blender/decor.py).
	_loot("Bijoux", 400, 0.5, Vector3(0.25, 0.14, 0.18), 0.3, Color(1.0, 0.85, 0.2), Vector3(-5.55, 0.97, -5.45), 0.0, "jewels")
	_loot("Montre en or", 700, 0.3, Vector3(0.15, 0.08, 0.15), 0.8, Color(0.95, 0.75, 0.1), Vector3(-4.55, 0.95, -5.2), 0.0, "watch")
	_loot("Vase Ming", 900, 4.0, Vector3(0.4, 0.6, 0.4), 2.0, Color(0.3, 0.5, 0.95), Vector3(4.0, 1.12, -2.2), 0.0, "vase")
	_loot("Tableau", 1500, 6.0, Vector3(1.0, 0.8, 0.08), 1.2, Color(0.8, 0.3, 0.3), Vector3(-0.35, 0.46, -3.5), -90.0, "painting")
	_loot("Console de jeu", 600, 3.0, Vector3(0.5, 0.15, 0.4), 1.0, Color(0.1, 0.1, 0.1), Vector3(5.4, 0.66, 2.0), 0.0, "console")
	_loot("Télévision", 800, 18.0, Vector3(1.45, 0.95, 0.3), 1.5, Color(0.1, 0.1, 0.1), Vector3(7.6, 1.25, 2.0), -90.0, "television")
	_loot("Ordinateur portable", 500, 2.0, Vector3(0.5, 0.3, 0.45), 1.2, Color(0.5, 0.5, 0.55), Vector3(-5.0, 1.05, -5.55), 0.0, "laptop")
	_loot("Coffre-fort", 5000, 120.0, Vector3(0.8, 0.8, 0.8), 0.0, Color(0.3, 0.32, 0.35), Vector3(-2.0, 0.45, -5.45), 0.0, "safe")
	_loot("Piano à queue", 12000, 250.0, Vector3(1.6, 1.1, 1.8), 1.0, Color(0.05, 0.05, 0.05), Vector3(-4.5, 0.6, 3.0), 0.0, "piano")
	# Des liasses de billets, petites et faciles à rater : elles vont dans le sac.
	for spot in [Vector3(5.95, 1.1, -5.45), Vector3(4.6, 0.83, -1.9), Vector3(-7.6, 1.85, 0.4)]:
		_loot("Liasse de billets", 250, 0.2, Vector3(0.16, 0.05, 0.08), 0.0, Color(0.45, 0.72, 0.42), spot, randf() * 90.0, "cash")
	# À l'étage.
	_loot("Collier de diamants", 3000, 0.3, Vector3(0.3, 0.08, 0.24), 0.2, Color(0.85, 0.95, 1.0), Vector3(0.35, FLOOR2 + 0.98, -3.0), 90.0, "necklace")
	for z in [-3.9, -3.3]: # Cachés sur le haut de l'armoire : il faut lever les yeux.
		_loot("Lingot d'or", 1000, 1.0, Vector3(0.2, 0.06, 0.09), 0.0, Color(1.0, 0.76, 0.18), Vector3(7.6, FLOOR2 + 2.16, z), 90.0, "goldBar")
	_loot("Statue en bronze", 2500, 35.0, Vector3(0.5, 0.75, 0.6), 0.3, Color(0.62, 0.4, 0.18), Vector3(-1.0, FLOOR2 + 1.4, 4.5), 180.0, "statue")
	_loot("Guitare de collection", 1800, 4.0, Vector3(0.42, 1.05, 0.14), 1.3, Color(0.78, 0.16, 0.12), Vector3(-6.0, FLOOR2 + 0.55, -5.7), 0.0, "guitar")


func _loot(item_name: String, value: int, mass: float, size: Vector3, fragility: float, color: Color, pos: Vector3,
		yaw_degrees := 0.0, model := "") -> void:
	var visual: Node3D = null
	if model != "":
		visual = Props.fitted("butin_loot/" + model, size)
	var item: LootScript = LootScript.new()
	# Nom et numéro fixes : le réseau désigne les objets par leur nom ou leur numéro.
	item.loot_index = loot_items().size()
	item.name = "Butin_%d" % item.loot_index
	item.setup(item_name, value, mass, size, fragility, color, visual)
	item.sound_material = LOOT_MATERIALS.get(item_name, "soft")
	item.position = pos
	item.rotation_degrees.y = yaw_degrees
	add_child(item)


# --- Camionnette et zone d'extraction ---------------------------------------------

func _build_van() -> void:
	Props.place(self, "butin_props/van", Vector3(0.0, 0.04, 16.0), 0.0, 1.0)
	# Le fourgon de la société de sécurité, garé dans la rue : les braqueurs attrapés y sont
	# enfermés, et leurs coéquipiers peuvent les libérer par les portes arrière.
	Props.place(self, "butin_props/securityVan", Vector3(14.0, 0.04, 21.0), 90.0, 1.0)
	security_van_door = Vector3(14.0 - 1.925 - 0.6, 0.1, 21.0)
	extraction_zone = ZoneScript.new()
	# Avec la camionnette plus grande (achetée à la planque), la zone de chargement s'élargit.
	if Net.team_has("camionnette"):
		extraction_zone.setup(Tuning.BIG_VAN_ZONE)
		extraction_zone.position = Vector3(0.0, 1.0, 12.0)
	else:
		extraction_zone.setup(Vector3(4.0, 2.0, 3.0))
		extraction_zone.position = Vector3(0.0, 1.0, 12.25)
	add_child(extraction_zone)


# --- Navigation des gardes -------------------------------------------------------

## Calcule la carte des zones où les gardes peuvent marcher, à partir des blocs du décor.
## Les gardes s'en servent pour contourner les murs et les meubles.
func _build_navigation() -> void:
	var nav := NavigationMesh.new()
	# La carte est découpée en cases de 0,25 m : ces valeurs doivent en être des multiples.
	nav.agent_radius = 0.5
	# Plus petit que le vrai garde (1,8 m), sinon les cases arrondies rendent la porte d'entrée
	# (2,2 m) trop basse et les gardes ne sortent plus de la maison.
	nav.agent_height = 1.5
	nav.agent_max_climb = 0.25
	# On ne lit que les blocs fixes (StaticBody3D) : le butin qui bouge n'est pas un mur.
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_WITH_CHILDREN
	nav.geometry_source_group_name = &"navigation_source"
	add_to_group(&"navigation_source")

	var region := NavigationRegion3D.new()
	region.navigation_mesh = nav
	add_child(region)
	region.bake_navigation_mesh(false) # false = tout de suite, sans attendre.


## Tous les objets de butin de la carte.
func loot_items() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c.has_method("current_value"))
