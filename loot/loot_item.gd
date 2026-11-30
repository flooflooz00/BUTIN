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

var _last_speed := 0.0
## Délai de grâce au démarrage : les objets se posent sans s'abîmer.
var _hit_cooldown := 1.0
var _material: StandardMaterial3D


func setup(p_name: String, p_value: int, p_mass: float, size: Vector3, p_fragility: float, color: Color) -> void:
	item_name = p_name
	base_value = p_value
	value = p_value
	mass = p_mass
	fragility = p_fragility

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	_material = StandardMaterial3D.new()
	_material.albedo_color = color
	box.material = _material
	mesh.mesh = box
	add_child(mesh)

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
		return
	_hit_cooldown = 0.25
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
	_material.albedo_color = Color(0.25, 0.25, 0.25)
	NoiseBus.emit_noise(global_position, 1.0)
	broke.emit(self)
