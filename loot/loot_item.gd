extends RigidBody3D
## Un objet de butin : il a une valeur, une fragilité, et perd de la valeur quand il se cogne.

const Tuning := preload("res://core/tuning.gd")

signal value_changed(item: RigidBody3D)
signal broke(item: RigidBody3D)

var item_name := "Objet"
var base_value := 100
var value := 100
## 0 = incassable, 1 = normal, 2 = très fragile.
var fragility := 1.0
var is_broken := false
## Matière pour le son des chocs : "glass", "metal", "wood", "plastic" ou "soft".
var sound_material := "soft"

var _last_speed := 0.0
## Délai de grâce au démarrage : les objets se posent sans s'abîmer.
var _hit_cooldown := 1.0
var _visual: Node3D


## visual : le modèle 3D de l'objet, déjà à la bonne taille. Sans modèle, on affiche une boîte de la couleur donnée.
func setup(p_name: String, p_value: int, p_mass: float, size: Vector3, p_fragility: float, color: Color,
		visual: Node3D = null) -> void:
	item_name = p_name
	base_value = p_value
	value = p_value
	mass = p_mass
	fragility = p_fragility

	if visual == null:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		box.material = mat
		mesh.mesh = box
		visual = mesh
	_visual = visual
	add_child(_visual)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	add_child(col)

	# Nécessaire pour détecter les chocs.
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_hit_cooldown = maxf(0.0, _hit_cooldown - delta)
	_last_speed = linear_velocity.length()


func current_value() -> int:
	return 0 if is_broken else value


func is_heavy() -> bool:
	return mass > Tuning.LIFT_LIMIT


func describe() -> String:
	if is_broken:
		return "%s — CASSÉ (0 $)" % item_name
	var text := "%s — %d $" % [item_name, value]
	if value < base_value:
		text += "  (abîmé, valait %d $)" % base_value
	if is_heavy():
		text += "\nTrop lourd : il faut le traîner (ou être plusieurs)"
	elif fragility >= 1.5:
		text += "\nFragile !"
	return text


func _on_body_entered(body: Node) -> void:
	if is_broken or _hit_cooldown > 0.0:
		return
	var impact := _last_speed
	if impact < Tuning.SAFE_IMPACT_SPEED:
		# Petit choc : on l'entend, mais il ne fait pas de dégât et les gardes ne l'entendent pas.
		if impact > 1.0:
			_hit_cooldown = 0.15
			Sfx.play_impact(sound_material, global_position, impact)
		return
	_hit_cooldown = 0.25
	Sfx.play_impact(sound_material, global_position, impact)
	if body.has_method("take_hit"):
		body.call("take_hit", impact * mass) # Un garde touché peut être assommé.
	NoiseBus.emit_noise(global_position, impact / 10.0)
	if fragility <= 0.0:
		return
	var loss := int(base_value * Tuning.DAMAGE_PER_SPEED * (impact - Tuning.SAFE_IMPACT_SPEED) * fragility)
	value = maxi(0, value - maxi(loss, 1))
	if value <= int(base_value * Tuning.BROKEN_RATIO):
		_break()
	value_changed.emit(self)


func _break() -> void:
	is_broken = true
	value = 0
	# Bruit de casse : verre pour tout ce qui a un écran ou de la porcelaine, sinon un gros choc.
	if sound_material == "glass":
		Sfx.play_3d("impact/impactGlass_heavy", global_position, 4.0)
	Sfx.play_3d("impact/impactPlank_medium", global_position, 2.0, 0.15)
	# Tout le modèle devient gris foncé.
	var broken_mat := StandardMaterial3D.new()
	broken_mat.albedo_color = Color(0.22, 0.22, 0.22)
	broken_mat.roughness = 1.0
	_set_material(_visual, broken_mat)
	NoiseBus.emit_noise(global_position, 1.0)
	broke.emit(self)


func _set_material(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for child in node.get_children():
		_set_material(child, mat)
