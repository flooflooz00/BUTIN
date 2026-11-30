extends RefCounted
## Modèles low-poly du butin qui n'existe pas dans les packs Kenney, construits avec des formes simples.
## Chaque fonction renvoie un Node3D centré, qui tient dans la boîte « size » de l'objet.
## Style : couleurs franches et un peu brillantes, pour que le butin ressorte dans la nuit.


static func build(kind: String, size: Vector3) -> Node3D:
	match kind:
		"piano":
			return piano(size)
		"safe":
			return safe(size)
		"painting":
			return painting(size)
		"vase":
			return vase(size)
		"jewels":
			return jewels(size)
		"watch":
			return watch(size)
		"console":
			return console(size)
	return null


static func piano(s: Vector3) -> Node3D:
	var root := Node3D.new()
	var black := Color(0.06, 0.06, 0.07)
	var leg_h := s.y * 0.45
	var body_h := s.y * 0.3
	# Caisse et couvercle entrouvert.
	_box(root, Vector3(s.x, body_h, s.z * 0.85), Vector3(0, -s.y / 2 + leg_h + body_h / 2, -s.z * 0.075), black, 0.15)
	var lid := _box(root, Vector3(s.x * 0.95, 0.04, s.z * 0.8), Vector3(0, -s.y / 2 + leg_h + body_h + s.y * 0.12, -s.z * 0.12), black, 0.15)
	lid.rotation_degrees.x = 18.0
	# Clavier : touches blanches, puis touches noires par-dessus.
	var keys_y := -s.y / 2 + leg_h + body_h * 0.55
	_box(root, Vector3(s.x * 0.9, 0.06, s.z * 0.15), Vector3(0, keys_y, s.z * 0.42), Color(0.95, 0.94, 0.9), 0.4)
	for i in 14:
		var x := -s.x * 0.42 + i * s.x * 0.84 / 13.0
		if i % 7 != 2 and i % 7 != 6:
			_box(root, Vector3(0.04, 0.05, s.z * 0.08), Vector3(x, keys_y + 0.04, s.z * 0.39), black, 0.3)
	# Trois pieds.
	for p in [Vector3(-s.x * 0.4, 0, s.z * 0.3), Vector3(s.x * 0.4, 0, s.z * 0.3), Vector3(0, 0, -s.z * 0.4)]:
		_box(root, Vector3(0.12, leg_h, 0.12), Vector3(p.x, -s.y / 2 + leg_h / 2, p.z), black, 0.2)
	return root


static func safe(s: Vector3) -> Node3D:
	var root := Node3D.new()
	_box(root, s, Vector3.ZERO, Color(0.28, 0.31, 0.34), 0.35, 0.6)
	# Porte en léger relief, cadran et poignée dorés.
	_box(root, Vector3(s.x * 0.8, s.y * 0.8, 0.04), Vector3(0, 0, s.z / 2 + 0.02), Color(0.33, 0.36, 0.4), 0.35, 0.6)
	var dial := _cylinder(root, s.x * 0.12, 0.05, Vector3(-s.x * 0.15, s.y * 0.1, s.z / 2 + 0.06), Color(1.0, 0.78, 0.24), 0.25, 0.9)
	dial.rotation_degrees.x = 90.0
	_box(root, Vector3(0.05, s.y * 0.3, 0.05), Vector3(s.x * 0.22, 0, s.z / 2 + 0.07), Color(1.0, 0.78, 0.24), 0.25, 0.9)
	return root


static func painting(s: Vector3) -> Node3D:
	var root := Node3D.new()
	var gold := Color(0.85, 0.62, 0.2)
	_box(root, s, Vector3.ZERO, gold, 0.3, 0.7) # Cadre
	# Toile : un ciel, une colline et un soleil, en aplats de couleur.
	var depth := s.z / 2 + 0.005
	var w := s.x * 0.82
	var h := s.y * 0.78
	_box(root, Vector3(w, h * 0.6, 0.01), Vector3(0, h * 0.2, depth), Color(0.24, 0.55, 0.9), 0.8)
	_box(root, Vector3(w, h * 0.4, 0.01), Vector3(0, -h * 0.3, depth), Color(0.91, 0.27, 0.24), 0.8)
	_box(root, Vector3(w * 0.2, w * 0.2, 0.012), Vector3(w * 0.25, h * 0.28, depth), Color(1.0, 0.85, 0.3), 0.8)
	return root


static func vase(s: Vector3) -> Node3D:
	var root := Node3D.new()
	var blue := Color(0.24, 0.45, 0.92)
	var white := Color(0.95, 0.95, 1.0)
	var r := minf(s.x, s.z) / 2
	_cylinder(root, r * 0.6, s.y * 0.15, Vector3(0, -s.y * 0.425, 0), blue, 0.2) # Pied
	_cylinder(root, r, s.y * 0.45, Vector3(0, -s.y * 0.125, 0), white, 0.2) # Panse
	_cylinder(root, r * 1.01, s.y * 0.1, Vector3(0, -s.y * 0.1, 0), blue, 0.2) # Bande décorée
	_cylinder(root, r * 0.4, s.y * 0.3, Vector3(0, s.y * 0.25, 0), white, 0.2) # Col
	_cylinder(root, r * 0.55, s.y * 0.05, Vector3(0, s.y * 0.425, 0), blue, 0.2) # Lèvre
	return root


static func jewels(s: Vector3) -> Node3D:
	var root := Node3D.new()
	# Petit coffret rouge, couvercle ouvert, perles et pierres qui dépassent.
	_box(root, Vector3(s.x, s.y * 0.6, s.z), Vector3(0, -s.y * 0.2, 0), Color(0.75, 0.12, 0.18), 0.5)
	var lid := _box(root, Vector3(s.x, 0.02, s.z), Vector3(0, s.y * 0.2, -s.z * 0.45), Color(0.75, 0.12, 0.18), 0.5)
	lid.rotation_degrees.x = -70.0
	var colors := [Color(1.0, 0.8, 0.24), Color(0.3, 0.85, 1.0), Color(0.95, 0.95, 1.0), Color(0.9, 0.2, 0.6)]
	for i in 4:
		var x := -s.x * 0.3 + i * s.x * 0.2
		_sphere(root, s.y * 0.18, Vector3(x, s.y * 0.15, 0), colors[i], 0.1, 0.6)
	return root


static func watch(s: Vector3) -> Node3D:
	var root := Node3D.new()
	var gold := Color(1.0, 0.78, 0.24)
	_box(root, Vector3(s.x * 0.35, s.y * 0.4, s.z), Vector3(0, -s.y * 0.2, 0), Color(0.35, 0.2, 0.1), 0.6) # Bracelet
	_cylinder(root, s.x * 0.45, s.y * 0.6, Vector3(0, s.y * 0.1, 0), gold, 0.2, 0.9) # Boîtier
	_cylinder(root, s.x * 0.36, s.y * 0.05, Vector3(0, s.y * 0.42, 0), Color(0.97, 0.96, 0.9), 0.3) # Cadran
	return root


static func console(s: Vector3) -> Node3D:
	var root := Node3D.new()
	_box(root, s * Vector3(1.0, 0.8, 1.0), Vector3(0, -s.y * 0.1, 0), Color(0.08, 0.08, 0.1), 0.3)
	_box(root, Vector3(s.x * 0.9, s.y * 0.2, s.z * 0.9), Vector3(0, s.y * 0.4, 0), Color(0.92, 0.92, 0.95), 0.3)
	_box(root, Vector3(s.x * 0.15, 0.01, 0.02), Vector3(-s.x * 0.3, s.y * 0.1, s.z / 2), Color(0.2, 0.6, 1.0), 0.3, 0.0, 2.0) # Voyant
	return root


# --- Formes de base ------------------------------------------------------------------

static func _material(color: Color, roughness: float, metallic := 0.0, glow := 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	return mat


static func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, roughness: float,
		metallic := 0.0, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color, roughness, metallic, glow)
	return _add(parent, mesh, pos)


static func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color,
		roughness: float, metallic := 0.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10 # Peu de faces : style low-poly.
	mesh.rings = 1
	mesh.material = _material(color, roughness, metallic)
	return _add(parent, mesh, pos)


static func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, roughness: float,
		metallic := 0.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _material(color, roughness, metallic)
	return _add(parent, mesh, pos)


static func _add(parent: Node3D, mesh: Mesh, pos: Vector3) -> MeshInstance3D:
	var inst := MeshInstance3D.new()
	inst.mesh = mesh
	inst.position = pos
	parent.add_child(inst)
	return inst
