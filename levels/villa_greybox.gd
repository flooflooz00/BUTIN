extends Node3D
## « La villa du notaire », version maquette en blocs gris (greybox).
## Tout est construit par le code pour pouvoir modifier la carte facilement.
## Plan : maison de 16 x 12 m centrée sur l'origine, porte d'entrée au sud,
## bureau fermé au nord-ouest, camionnette garée au sud.

const LootScript := preload("res://loot/loot_item.gd")
const ZoneScript := preload("res://core/extraction_zone.gd")

const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 0.2

var player_spawn := Vector3(0.0, 0.1, 9.0)
var player_spawn_yaw := 0.0 # Regarde vers le nord, donc vers la maison.
var extraction_zone: ZoneScript
## Routes de patrouille des gardes : une liste de points par garde, parcourue en aller-retour.
var guard_routes: Array = [
	# Garde de l'intérieur : salon, puis le bureau du notaire.
	[Vector3(5.0, 0.1, 4.0), Vector3(5.0, 0.1, -4.5), Vector3(-3.25, 0.1, 0.5), Vector3(-5.5, 0.1, -3.0)],
	# Garde de l'extérieur : fait le tour par l'arrière de la maison.
	[Vector3(11.0, 0.1, 3.0), Vector3(11.0, 0.1, -9.0), Vector3(-11.0, 0.1, -9.0), Vector3(-11.0, 0.1, 3.0)],
]


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_house()
	_build_furniture()
	_spawn_loot()
	_build_van()
	_build_navigation()


# --- Ambiance -----------------------------------------------------------------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.04, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.4, 0.6)
	env.ambient_light_energy = 0.35
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.6, 0.7, 1.0)
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50.0, 30.0, 0.0)
	add_child(moon)

	# Lampes chaudes à l'intérieur.
	_lamp(Vector3(-4.0, 2.6, -3.5))
	_lamp(Vector3(4.0, 2.6, -3.0))
	_lamp(Vector3(0.0, 2.6, 3.0))


func _lamp(pos: Vector3) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = Color(1.0, 0.8, 0.55)
	light.light_energy = 1.4
	light.omni_range = 8.0
	light.shadow_enabled = true
	add_child(light)


# --- Construction ---------------------------------------------------------------

func _block(size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	box.material = mat
	mesh.mesh = box
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	add_child(body)
	return body


func _wall(size_xz: Vector2, center_xz: Vector2) -> void:
	var color := Color(0.78, 0.74, 0.68)
	_block(Vector3(size_xz.x, WALL_HEIGHT, size_xz.y), Vector3(center_xz.x, WALL_HEIGHT / 2.0, center_xz.y), color)


func _build_ground() -> void:
	_block(Vector3(60.0, 0.2, 60.0), Vector3(0.0, -0.1, 0.0), Color(0.18, 0.3, 0.16)) # Pelouse
	_block(Vector3(16.0, 0.05, 12.0), Vector3(0.0, 0.025, 0.0), Color(0.45, 0.3, 0.2)) # Parquet
	_block(Vector3(3.0, 0.04, 8.0), Vector3(0.0, 0.02, 10.0), Color(0.35, 0.35, 0.38)) # Allée


func _build_house() -> void:
	var t := WALL_THICKNESS
	# Murs extérieurs.
	_wall(Vector2(16.0, t), Vector2(0.0, -6.0)) # Nord
	_wall(Vector2(t, 12.0), Vector2(-8.0, 0.0)) # Ouest
	_wall(Vector2(t, 12.0), Vector2(8.0, 0.0)) # Est
	# Sud, avec une porte de 2 m au milieu.
	_wall(Vector2(7.0, t), Vector2(-4.5, 6.0))
	_wall(Vector2(7.0, t), Vector2(4.5, 6.0))
	_block(Vector3(2.0, 0.8, t), Vector3(0.0, 2.6, 6.0), Color(0.78, 0.74, 0.68)) # Linteau

	# Bureau au nord-ouest (x de -8 à 0, z de -6 à -1), avec une porte.
	_wall(Vector2(t, 5.0), Vector2(0.0, -3.5))
	_wall(Vector2(4.0, t), Vector2(-6.0, -1.0))
	_wall(Vector2(2.5, t), Vector2(-1.25, -1.0))

	# Plafond.
	_block(Vector3(16.4, 0.2, 12.4), Vector3(0.0, WALL_HEIGHT + 0.1, 0.0), Color(0.6, 0.58, 0.55))


func _build_furniture() -> void:
	var wood := Color(0.35, 0.22, 0.12)
	_block(Vector3(2.0, 0.8, 1.0), Vector3(-5.0, 0.4, -4.8), wood) # Bureau du notaire
	_block(Vector3(3.0, 0.9, 1.0), Vector3(4.0, 0.45, 2.0), Color(0.3, 0.3, 0.45)) # Canapé
	_block(Vector3(1.6, 0.75, 1.6), Vector3(4.0, 0.375, -3.0), wood) # Table du salon
	_block(Vector3(0.6, 2.0, 2.5), Vector3(7.5, 1.0, -3.0), wood) # Bibliothèque


func _spawn_loot() -> void:
	# nom, valeur ($), masse (kg), taille (m), fragilité, couleur, position
	_loot("Bijoux", 400, 0.5, Vector3(0.2, 0.1, 0.2), 0.3, Color(1.0, 0.85, 0.2), Vector3(-5.2, 0.9, -4.8))
	_loot("Montre en or", 700, 0.3, Vector3(0.15, 0.08, 0.15), 0.8, Color(0.95, 0.75, 0.1), Vector3(-4.5, 0.9, -4.6))
	_loot("Vase Ming", 900, 4.0, Vector3(0.4, 0.6, 0.4), 2.0, Color(0.3, 0.5, 0.95), Vector3(4.0, 1.1, -3.0))
	_loot("Tableau", 1500, 6.0, Vector3(1.0, 0.8, 0.08), 1.2, Color(0.8, 0.3, 0.3), Vector3(-7.7, 0.46, -3.5), 90.0)
	_loot("Console de jeu", 600, 3.0, Vector3(0.5, 0.15, 0.4), 1.0, Color(0.1, 0.1, 0.1), Vector3(4.0, 1.0, 2.0))
	_loot("Coffre-fort", 5000, 120.0, Vector3(0.8, 0.8, 0.8), 0.0, Color(0.3, 0.32, 0.35), Vector3(-2.0, 0.45, -5.2))
	_loot("Piano à queue", 12000, 250.0, Vector3(1.6, 1.1, 1.8), 1.0, Color(0.05, 0.05, 0.05), Vector3(-4.5, 0.6, 3.0))


func _loot(item_name: String, value: int, mass: float, size: Vector3, fragility: float, color: Color, pos: Vector3, yaw_degrees := 0.0) -> void:
	var item: LootScript = LootScript.new()
	item.setup(item_name, value, mass, size, fragility, color)
	item.position = pos
	item.rotation_degrees.y = yaw_degrees
	add_child(item)


func _build_van() -> void:
	# Camionnette (simple bloc) garée au bout de l'allée.
	_block(Vector3(2.2, 2.0, 4.5), Vector3(0.0, 1.0, 16.0), Color(0.95, 0.8, 0.1))
	extraction_zone = ZoneScript.new()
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
