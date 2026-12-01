extends Node3D
## La base commune à toutes les cartes (villa, bijouterie, musée…).
##
## Une carte est construite par code : elle remplit les propriétés ci-dessous (point de
## départ, rondes des gardes, alarme, zone de chargement…) que la partie (core/main.gd)
## utilise, et elle se sert des outils de construction communs (blocs, meubles, butin…).

const LootScript := preload("res://loot/loot_item.gd")
const SpecialLootScript := preload("res://loot/special_loot.gd")
const ZoneScript := preload("res://core/extraction_zone.gd")
const Props := preload("res://levels/props.gd")
const Tuning := preload("res://core/tuning.gd")
const GlassScript := preload("res://levels/breakable_glass.gd")
const AlarmScript := preload("res://core/alarm.gd")
const Surfaces := preload("res://levels/surfaces.gd")

const COLOR_LAMP := Color(1.0, 0.78, 0.5)

## Là où les braqueurs arrivent, et vers où ils regardent.
var player_spawn := Vector3.ZERO
var player_spawn_yaw := 0.0
## La zone de chargement derrière la camionnette.
var extraction_zone: ZoneScript
## Là où il faut se tenir (derrière le fourgon de sécurité) pour libérer un coéquipier attrapé.
var security_van_door := Vector3.ZERO
## L'alarme de la carte.
var alarm: AlarmScript
## Les rondes des gardes : une liste de points par garde, parcourue en aller-retour.
var guard_routes: Array = []
## Les points entre lesquels le chien se promène (vide : pas de chien).
var dog_roam_points: Array[Vector3] = []
## La matière de chaque objet de butin (le bruit qu'il fait en se cognant), par nom.
var loot_materials := {}
## Le dessin des blocs selon leur couleur : couleur -> [matière, taille d'une répétition (m)].
## Matières : brick, stone, pavers, tiles, big_tiles, planks, wallpaper, shingles, carpet,
## grass, asphalt, concrete, metal, plaster (voir levels/surfaces.gd).
var surface_patterns := {}


## Le boîtier d'alarme (accroché à un mur) et la sirène (sur la façade).
func _place_alarm(panel_position: Vector3, panel_yaw: float, siren_position: Vector3) -> void:
	alarm = AlarmScript.new()
	alarm.name = "Alarme"
	add_child(alarm)
	alarm.setup(panel_position, panel_yaw, siren_position)


## La camionnette de fuite (face à la rue, vers +Z), sa zone de chargement, et le fourgon
## de la société de sécurité (garé dans la rue, vers +X) où sont enfermés les joueurs attrapés.
func _place_getaway(van_position: Vector3, zone_center: Vector3, security_van_position: Vector3) -> void:
	Props.place(self, "butin_props/van", van_position, 0.0, 1.0)
	extraction_zone = ZoneScript.new()
	# Avec la camionnette plus grande (achetée à la planque), la zone de chargement s'élargit.
	if Net.team_has("camionnette"):
		extraction_zone.setup(Tuning.BIG_VAN_ZONE)
		extraction_zone.position = zone_center + Vector3(0.0, 0.0, -0.25)
	else:
		extraction_zone.setup(Vector3(4.0, 2.0, 3.0))
		extraction_zone.position = zone_center
	add_child(extraction_zone)
	Props.place(self, "butin_props/securityVan", security_van_position, 90.0, 1.0)
	security_van_door = Vector3(security_van_position.x - 1.925 - 0.6, 0.1, security_van_position.z)


func _light(pos: Vector3, energy: float, light_range: float, shadows: bool) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = COLOR_LAMP
	light.light_energy = energy
	light.omni_range = light_range
	light.shadow_enabled = shadows
	add_child(light)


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
	if surface_patterns.has(color):
		var pattern: Array = surface_patterns[color]
		Surfaces.apply(mat, pattern[0], pattern[1])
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


## Habille la face extérieure des murs du tour d'un bâtiment : une fine plaque de outer_color
## (avec sa matière) posée contre chaque mur de couleur inner_color qui longe les bords de bounds
## (rectangle x/z du bâtiment). Dedans, les mêmes murs gardent leur matière d'intérieur.
func _outer_skin(inner_color: Color, outer_color: Color, bounds: Rect2) -> void:
	var skin := 0.006
	for child in get_children():
		if child.get_child_count() == 0 or not child.get_child(0) is MeshInstance3D:
			continue
		var box := (child.get_child(0) as MeshInstance3D).mesh as BoxMesh
		if box == null or (box.material as StandardMaterial3D).albedo_color != inner_color:
			continue
		var pos: Vector3 = child.position
		var size := box.size
		if size.x > size.z:
			for edge in [bounds.position.y, bounds.end.y]:
				if absf(pos.z - edge) < 0.2:
					var out := signf(edge - bounds.get_center().y)
					_block(Vector3(size.x, size.y, skin), Vector3(pos.x, pos.y, pos.z + out * (size.z + skin) / 2.0), outer_color, 0.9, false)
		else:
			for edge in [bounds.position.x, bounds.end.x]:
				if absf(pos.x - edge) < 0.2:
					var out := signf(edge - bounds.get_center().x)
					_block(Vector3(skin, size.y, size.z), Vector3(pos.x + out * (size.x + skin) / 2.0, pos.y, pos.z), outer_color, 0.9, false)


func _glow(node: Node3D, color: Color, energy: float) -> void:
	var mesh := node.get_child(0) as MeshInstance3D
	var mat := (mesh.mesh as BoxMesh).material as StandardMaterial3D
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy


func _furniture(model: String, x: float, z: float, yaw := 0.0, y := 0.05, solid := true) -> Node3D:
	return Props.place(self, "butin_props/" + model, Vector3(x, y, z), yaw, 1.0, solid)


func _nature(model: String, x: float, z: float, yaw := 0.0, collision := Vector3.ONE, solid := true) -> void:
	Props.place(self, "butin_props/" + model, Vector3(x, 0.0, z), yaw, 1.0, solid, collision)


func _loot(item_name: String, value: int, mass: float, size: Vector3, fragility: float, color: Color, pos: Vector3,
		yaw_degrees := 0.0, model := "", special := "") -> void:
	var visual: Node3D = null
	if model != "":
		visual = Props.fitted("butin_loot/" + model, size)
	# special : "perroquet" ou "nitro" pour un objet spécial (voir loot/special_loot.gd).
	var item: LootScript = SpecialLootScript.new() if special != "" else LootScript.new()
	if special != "":
		item.set("kind", special)
	# Nom et numéro fixes : le réseau désigne les objets par leur nom ou leur numéro.
	item.loot_index = loot_items().size()
	item.name = "Butin_%d" % item.loot_index
	item.setup(item_name, value, mass, size, fragility, color, visual)
	item.sound_material = loot_materials.get(item_name, "soft")
	item.position = pos
	item.rotation_degrees.y = yaw_degrees
	add_child(item)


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
