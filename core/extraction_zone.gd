extends Area3D
## Zone derrière la camionnette : seul le butin posé ici compte à la fin de la partie.


func setup(size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	add_child(col)

	# Repère visuel vert semi-transparent.
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.2, 1.0, 0.35, 0.12)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	box.material = mat
	mesh.mesh = box
	add_child(mesh)


## Valeur totale du butin intact actuellement dans la zone.
func secured_value() -> int:
	var total := 0
	for body in get_overlapping_bodies():
		if body.has_method("current_value"):
			total += int(body.call("current_value"))
	return total


func has_player(player: Node) -> bool:
	return player in get_overlapping_bodies()


## Les objets de butin intacts actuellement dans la zone.
func secured_items() -> Array:
	var items := []
	for body in get_overlapping_bodies():
		if body.has_method("current_value") and int(body.call("current_value")) > 0:
			items.append(body)
	return items
